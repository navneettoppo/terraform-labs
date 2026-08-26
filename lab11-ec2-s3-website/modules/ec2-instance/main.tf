locals {
  # user_data installs a web server and serves an HTML page that links to the
  # S3-hosted static site, tying the two services together.
  user_data = <<-EOT
    #!/bin/bash
    yum install -y httpd
    systemctl enable httpd
    systemctl start httpd
    cat > /var/www/html/index.html <<'HTML'
    <!doctype html>
    <html>
      <head><title>${var.name}</title></head>
      <body>
        <h1>Served from EC2 (${var.name})</h1>
        <p>The static assets live in S3: <a href="${var.website_url}">${var.website_url}</a></p>
      </body>
    </html>
    HTML
  EOT
}

resource "aws_security_group" "web" {
  name        = "${var.name}-sg"
  description = "Allow HTTP and SSH"

  dynamic "ingress" {
    for_each = { http = 80, ssh = 22 }
    content {
      description = "Allow ${ingress.key}"
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = var.tags
}

resource "aws_instance" "web" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  vpc_security_group_ids = [aws_security_group.web.id]
  user_data              = local.user_data

  tags = merge(var.tags, { Name = var.name })
}
