variable "env" {
  type        = string
  description = "Environment name"
  default     = "dev"
}

variable "name_prefix" {
  type        = string
  description = "Prefix for all resource names"
  default     = "ls-lab11"
}

variable "ami_id" {
  type        = string
  description = "AMI to launch (any ami-* placeholder works against LocalStack)"
  default     = "ami-0c55b159cbfafe1f0"
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type"
  default     = "t3.micro"
}
