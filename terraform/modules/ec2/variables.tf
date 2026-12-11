variable "project_name" {
  description = "Name used for EC2 resources."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC for the security group."
  type        = string
}

variable "subnet_id" {
  description = "ID of the subnet for the EC2 instance."
  type        = string
}

variable "ecr_repository_arn" {
  description = "ARN of the ECR repository used by CI and CD."
  type        = string
}

variable "ssh_public_key" {
  description = "Public SSH key installed on the EC2 instance."
  type        = string
}

variable "ssh_allowed_cidr" {
  description = "IPv4 CIDR allowed to connect to the instance over SSH."
  type        = string
}

variable "user_data" {
  description = "Startup script for the EC2 instance."
  type        = string
  sensitive   = true
}
