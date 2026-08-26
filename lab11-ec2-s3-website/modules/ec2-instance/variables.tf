variable "name" {
  type        = string
  description = "Name tag for the EC2 instance"
}

variable "ami_id" {
  type        = string
  description = "AMI ID to launch (LocalStack accepts any ami-* placeholder)"
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type"
  default     = "t3.micro"
}

variable "website_url" {
  type        = string
  description = "URL of the S3 static site, embedded in the instance landing page"
  default     = ""
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the instance and security group"
  default     = {}
}
