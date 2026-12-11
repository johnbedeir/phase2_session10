output "aws_region" {
  description = "Region used by the GitHub Actions workflows."
  value       = var.aws_region
}

output "ecr_repository_name" {
  description = "Value for the GitHub ECR_REPOSITORY variable."
  value       = module.ecr.repository_name
}

output "ecr_repository_url" {
  description = "Full URL of the application ECR repository."
  value       = module.ecr.repository_url
}

output "ec2_instance_id" {
  description = "ID of the EC2 application instance."
  value       = module.ec2.instance_id
}

output "application_url" {
  description = "Public URL of the application after its first deployment."
  value       = "http://${module.ec2.public_ip}"
}

