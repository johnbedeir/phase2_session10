variable "aws_region" {
  description = "AWS region in which to create all resources."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name used for resources and tags."
  type        = string
  default     = "session10"
}

variable "instance_type" {
  description = "EC2 instance type used by the application server."
  type        = string
  default     = "t3.micro"
}

variable "ssh_public_key" {
  description = "Public SSH key installed on the EC2 instance."
  type        = string
}

variable "ssh_allowed_cidr" {
  description = "IPv4 CIDR allowed to connect to EC2 over SSH."
  type        = string
  default     = "0.0.0.0/0"
}
