# Session 10: Deploy a Docker Application to AWS

## Prerequisites

Install:

- Terraform 1.10 or newer
- AWS CLI
- Git

You also need:

- An AWS account
- A default VPC in the selected AWS region
- AWS credentials for Terraform with permission to create the resources in
  this project
- A GitHub repository whose root contains the Session 10 files

AWS resources can create charges. Destroy them when the exercise is complete.

## 1. Check Your AWS Login

Configure the AWS CLI if it has not already been configured:

```bash
aws configure
```

Confirm the account and identity:

```bash
aws sts get-caller-identity
```

## 2. Create the Infrastructure

First create a short-lived runner registration token:

1. In GitHub, open **Settings > Actions > Runners**.
2. Select **New self-hosted runner**.
3. Select **Linux** and **x64**.
4. Copy the token shown in GitHub's `./config.sh` command.

Open `terraform/terraform.tfvars` and set:

```hcl
github_repository_url = "https://github.com/YOUR_USERNAME/YOUR_REPOSITORY"
github_runner_token   = "TOKEN_FROM_GITHUB"
```

Then run:

```bash
cd terraform
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

Review the plan, then enter `yes`.

Do not commit `terraform.tfvars` or Terraform state. Display the Terraform
outputs:

```bash
terraform output
```

## 3. Run the Complete Pipeline

Commit the Session 10 project and push it to `main`:

```bash
cd ..
git add .
git commit -m "add session 10 AWS deployment"
git push origin main
```

## 4. Verify the Deployment

```bash
APPLICATION_URL="$(terraform -chdir=terraform output -raw application_url)"
curl "$APPLICATION_URL/"
curl "$APPLICATION_URL/health"
```

You can also open the `application_url` value in a browser.

## Destroy the Infrastructure

```bash
terraform -chdir=terraform destroy
```

