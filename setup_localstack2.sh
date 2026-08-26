#!/usr/bin/env bash
#
# install-localstack-stack.sh
#
# Installs on Ubuntu:
#   - Docker (Docker Engine + CLI + Compose plugin)
#   - Terraform (HashiCorp official apt repo)
#   - AWS CLI v2
#   - LocalStack (pip package) + LocalStack CLI
#   - tflocal (terraform-local) and awslocal (awscli-local) wrappers
#
# Then configures:
#   - A dummy/local AWS CLI profile so awslocal/tflocal work against LocalStack
#   - Prompts interactively for your LocalStack Auth Token (from
#     https://app.localstack.cloud/workspace/auth-token) and persists it
#     to ~/.localstack/auth.token and the current user's shell profile
#     (~/.bashrc) as LOCALSTACK_AUTH_TOKEN, then starts LocalStack.
#
# Usage:
#   chmod +x install-localstack-stack.sh
#   ./install-localstack-stack.sh
#
# Re-run safe: the script checks for existing installs and skips them.

set -euo pipefail

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
log()  { echo -e "\e[1;32m[+] $*\e[0m"; }
warn() { echo -e "\e[1;33m[!] $*\e[0m"; }
err()  { echo -e "\e[1;31m[x] $*\e[0m" >&2; }

require_cmd() { command -v "$1" >/dev/null 2>&1; }

if [[ $EUID -eq 0 ]]; then
    SUDO=""
else
    SUDO="sudo"
fi

USER_HOME="${HOME}"
SHELL_RC="${USER_HOME}/.bashrc"

# ---------------------------------------------------------------------------
# Distro detection (Ubuntu & Debian only)
# ---------------------------------------------------------------------------
if [[ ! -f /etc/os-release ]]; then
    err "Cannot detect OS (/etc/os-release missing). This script only supports Ubuntu and Debian."
    exit 1
fi
DISTRO_ID=$(. /etc/os-release && echo "$ID")
CODENAME=$(. /etc/os-release && echo "$VERSION_CODENAME")
case "$DISTRO_ID" in
    ubuntu|debian) ;;
    *)
        err "Unsupported distro '${DISTRO_ID}'. This script only supports Ubuntu and Debian."
        exit 1
        ;;
esac
log "Detected distro: ${DISTRO_ID} (${CODENAME})"

# ---------------------------------------------------------------------------
# 0. Base packages
# ---------------------------------------------------------------------------
log "Updating apt and installing base prerequisites..."
$SUDO apt-get update -y
$SUDO apt-get install -y \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    software-properties-common \
    unzip \
    jq \
    python3 \
    python3-pip \
    python3-venv

# ---------------------------------------------------------------------------
# 1. Docker
# ---------------------------------------------------------------------------
# On WSL, `docker` may exist only as a Docker-Desktop-WSL-integration shim
# that fails (prints a "enable WSL integration" message) when Docker Desktop
# isn't running/integrated. Treat that as "not installed" and install a real
# native Docker Engine inside this WSL distro instead.
if require_cmd docker && docker --version >/dev/null 2>&1; then
    log "Docker already installed: $(docker --version)"
else
    if require_cmd docker; then
        warn "Found a 'docker' command but it isn't functional (likely the Docker Desktop WSL shim without integration enabled)."
    fi
    log "Installing Docker Engine..."
    $SUDO install -m 0755 -d /etc/apt/keyrings
    curl -fsSL "https://download.docker.com/linux/${DISTRO_ID}/gpg" | $SUDO gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    $SUDO chmod a+r /etc/apt/keyrings/docker.gpg

    ARCH=$(dpkg --print-architecture)
    echo \
        "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/${DISTRO_ID} ${CODENAME} stable" \
        | $SUDO tee /etc/apt/sources.list.d/docker.list > /dev/null

    $SUDO apt-get update -y
    $SUDO apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

    log "Adding current user ($(whoami)) to docker group..."
    $SUDO usermod -aG docker "$(whoami)" || true
    warn "You must log out/in (or run 'newgrp docker') for the docker group change to take effect."
fi

log "Enabling and starting Docker service..."
$SUDO systemctl enable docker --now || warn "Could not enable/start docker via systemctl (may be running in a container)."

# ---------------------------------------------------------------------------
# 2. Terraform
# ---------------------------------------------------------------------------
if require_cmd terraform; then
    log "Terraform already installed: $(terraform version | head -n1)"
else
    log "Installing Terraform from HashiCorp apt repo..."
    curl -fsSL https://apt.releases.hashicorp.com/gpg | $SUDO gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com ${CODENAME} main" \
        | $SUDO tee /etc/apt/sources.list.d/hashicorp.list > /dev/null

    $SUDO apt-get update -y
    $SUDO apt-get install -y terraform
fi

# ---------------------------------------------------------------------------
# 3. AWS CLI v2
# ---------------------------------------------------------------------------
if require_cmd aws; then
    log "AWS CLI already installed: $(aws --version)"
else
    log "Installing AWS CLI v2..."
    TMP_DIR=$(mktemp -d)
    pushd "$TMP_DIR" > /dev/null
    ARCH=$(uname -m)
    if [[ "$ARCH" == "aarch64" ]]; then
        AWSCLI_URL="https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip"
    else
        AWSCLI_URL="https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip"
    fi
    curl -fsSL "$AWSCLI_URL" -o awscliv2.zip
    unzip -q awscliv2.zip
    $SUDO ./aws/install --update
    popd > /dev/null
    rm -rf "$TMP_DIR"
fi

# ---------------------------------------------------------------------------
# 4. CLI tools: localstack, awscli-local (awslocal), terraform-local (tflocal)
# ---------------------------------------------------------------------------
# Ubuntu 24.04+ marks the system Python as "externally managed" (PEP 668) and
# refuses plain `pip install`. Use pipx, which installs each CLI tool into its
# own isolated venv and symlinks the executable onto the PATH - this is the
# officially recommended way to install Python CLI applications on Ubuntu.
log "Installing pipx (for isolated Python CLI tool installs)..."
$SUDO apt-get install -y pipx
pipx ensurepath >/dev/null 2>&1 || true

log "Installing/upgrading CLI tools via pipx: localstack, awscli-local, terraform-local..."
pipx install --force localstack
pipx install --force awscli-local
pipx install --force terraform-local

# Ensure pipx's bin dir (~/.local/bin) is on PATH for current and future shells
LOCAL_BIN="${USER_HOME}/.local/bin"
if [[ ":$PATH:" != *":${LOCAL_BIN}:"* ]]; then
    export PATH="${LOCAL_BIN}:${PATH}"
fi
if ! grep -qF "${LOCAL_BIN}" "$SHELL_RC" 2>/dev/null; then
    echo "export PATH=\"${LOCAL_BIN}:\$PATH\"" >> "$SHELL_RC"
    log "Added ${LOCAL_BIN} to PATH in ${SHELL_RC}"
fi

# ---------------------------------------------------------------------------
# 5. Configure a dummy AWS CLI profile for LocalStack (awslocal/tflocal need
#    *some* credentials configured, even though LocalStack doesn't validate them)
# ---------------------------------------------------------------------------
log "Configuring local AWS CLI profile for LocalStack use..."
mkdir -p "${USER_HOME}/.aws"
AWS_CONFIG="${USER_HOME}/.aws/config"
AWS_CREDS="${USER_HOME}/.aws/credentials"

if ! grep -q "\[profile localstack\]" "$AWS_CONFIG" 2>/dev/null; then
    cat >> "$AWS_CONFIG" <<EOF

[profile localstack]
region = us-east-1
output = json
EOF
fi

if ! grep -q "\[localstack\]" "$AWS_CREDS" 2>/dev/null; then
    cat >> "$AWS_CREDS" <<EOF

[localstack]
aws_access_key_id = test
aws_secret_access_key = test
EOF
fi
log "AWS profile 'localstack' configured (test/test dummy credentials, region us-east-1)."

# ---------------------------------------------------------------------------
# 6. LocalStack Auth Token — prompt & persist
# ---------------------------------------------------------------------------
LOCALSTACK_DIR="${USER_HOME}/.localstack"
TOKEN_FILE="${LOCALSTACK_DIR}/auth.token"
mkdir -p "$LOCALSTACK_DIR"

EXISTING_TOKEN=""
if [[ -f "$TOKEN_FILE" ]]; then
    EXISTING_TOKEN=$(cat "$TOKEN_FILE")
fi

if [[ -n "${LOCALSTACK_AUTH_TOKEN:-}" ]]; then
    log "Using LOCALSTACK_AUTH_TOKEN from current environment."
    AUTH_TOKEN="$LOCALSTACK_AUTH_TOKEN"
elif [[ -n "$EXISTING_TOKEN" ]]; then
    log "Found existing LocalStack auth token at ${TOKEN_FILE}."
    read -r -p "Reuse existing token? [Y/n]: " REUSE
    REUSE=${REUSE:-Y}
    if [[ "$REUSE" =~ ^[Yy]$ ]]; then
        AUTH_TOKEN="$EXISTING_TOKEN"
    else
        read -r -s -p "Enter your LocalStack Auth Token (from https://app.localstack.cloud/workspace/auth-token): " AUTH_TOKEN
        echo
    fi
else
    echo
    warn "A LocalStack Auth Token is required to unlock Pro features (optional for community edition)."
    warn "Get yours at: https://app.localstack.cloud/workspace/auth-token"
    read -r -s -p "Enter your LocalStack Auth Token (leave blank to skip / use free tier): " AUTH_TOKEN
    echo
fi

if [[ -n "${AUTH_TOKEN:-}" ]]; then
    echo -n "$AUTH_TOKEN" > "$TOKEN_FILE"
    chmod 600 "$TOKEN_FILE"

    if grep -q "^export LOCALSTACK_AUTH_TOKEN=" "$SHELL_RC" 2>/dev/null; then
        sed -i "s|^export LOCALSTACK_AUTH_TOKEN=.*|export LOCALSTACK_AUTH_TOKEN=\"${AUTH_TOKEN}\"|" "$SHELL_RC"
    else
        echo "export LOCALSTACK_AUTH_TOKEN=\"${AUTH_TOKEN}\"" >> "$SHELL_RC"
    fi
    export LOCALSTACK_AUTH_TOKEN="$AUTH_TOKEN"
    log "LocalStack auth token saved to ${TOKEN_FILE} and exported via ${SHELL_RC}."
else
    warn "No auth token provided — LocalStack will run in Community (free) mode."
fi

# ---------------------------------------------------------------------------
# 7. Environment defaults for awslocal / tflocal (endpoint + region)
# ---------------------------------------------------------------------------
log "Setting default AWS_PROFILE/AWS_DEFAULT_REGION for LocalStack tooling..."
for VAR_LINE in \
    'export AWS_PROFILE=localstack' \
    'export AWS_DEFAULT_REGION=us-east-1' \
    'export AWS_ACCESS_KEY_ID=test' \
    'export AWS_SECRET_ACCESS_KEY=test' \
    'export LOCALSTACK_ENDPOINT=http://localhost:4566' \
    'export TF_VAR_localstack_endpoint=http://localhost:4566'
do
    KEY="${VAR_LINE%%=*}"
    if grep -q "^export ${KEY}=" "$SHELL_RC" 2>/dev/null; then
        sed -i "s|^export ${KEY}=.*|${VAR_LINE}|" "$SHELL_RC"
    else
        echo "$VAR_LINE" >> "$SHELL_RC"
    fi
done

# ---------------------------------------------------------------------------
# 8. Start LocalStack
# ---------------------------------------------------------------------------
log "Starting LocalStack (docker) in the background..."
if require_cmd localstack; then
    "${LOCAL_BIN}/localstack" start -d || localstack start -d || warn "Could not auto-start LocalStack. Run 'localstack start -d' manually after re-login (docker group)."
else
    warn "localstack CLI not found on PATH yet — open a new shell (or 'source ${SHELL_RC}') and run 'localstack start -d'."
fi

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo
log "Installation complete. Versions installed:"
echo "  docker:     $(docker --version 2>/dev/null || echo 'not on PATH yet')"
echo "  terraform:  $(terraform version 2>/dev/null | head -n1 || echo 'not on PATH yet')"
echo "  aws:        $(aws --version 2>/dev/null || echo 'not on PATH yet')"
echo "  awslocal:   $(command -v awslocal || echo "${LOCAL_BIN}/awslocal (open new shell)")"
echo "  tflocal:    $(command -v tflocal || echo "${LOCAL_BIN}/tflocal (open new shell)")"
echo "  localstack: $(command -v localstack || echo "${LOCAL_BIN}/localstack (open new shell)")"
echo
warn "IMPORTANT: run 'source ~/.bashrc' or open a new terminal to load PATH/env changes."
warn "IMPORTANT: if Docker was just installed, log out/in (or 'newgrp docker') to use docker without sudo."
echo
log "Quick test once LocalStack is running:"
echo "   awslocal s3 mb s3://test-bucket"
echo "   awslocal s3 ls"
echo "   tflocal init && tflocal apply   # inside a terraform project targeting LocalStack"
 