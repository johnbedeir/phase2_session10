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
  description = "Value for the GitHub EC2_INSTANCE_ID variable."
  value       = module.ec2.instance_id
}

output "ec2_public_ip" {
  description = "Public IP address used to open the application."
  value       = module.ec2.public_ip
}

output "application_url" {
  description = "Public URL of the application after its first deployment."
  value       = "http://${module.ec2.public_ip}"
}

output "github_actions_policy_arn" {
  description = "Policy attached to the IAM user used by GitHub Actions."
  value       = aws_iam_policy.github_actions.arn
}

output "github_actions_user_name" {
  description = "IAM user for GitHub Actions CI credentials."
  value       = aws_iam_user.github_actions.name
}

