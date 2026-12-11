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

variable "github_repository_url" {
  description = "URL of the GitHub repository that owns the self-hosted runner."
  type        = string
}

variable "github_runner_token" {
  description = "Short-lived GitHub self-hosted runner registration token."
  type        = string
  sensitive   = true
}
