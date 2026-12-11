# Session 10: Deploy to EC2 with SSM

This permanent branch uses GitHub-hosted runners for CI and AWS Systems Manager
(SSM) for deployment. Its workflows run only on `ssm-deployment`. Do not merge
this branch into `main`.

SSM sends deployment commands to EC2 through AWS. No SSH key, SSH secret, or
open port 22 is required.

## Prerequisites

- Terraform 1.10 or newer
- AWS CLI
- Git
- An AWS account with a default VPC

## 1. Check AWS Access

```bash
aws configure
aws sts get-caller-identity
```

## 2. Create the Infrastructure

```bash
cd terraform
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
terraform output
```

Enter `yes` when Terraform asks for approval.

Terraform creates EC2, ECR, the CI IAM user, and the IAM permissions required
for ECR and SSM.

## 3. Create the CI Access Key

In the AWS console:

1. Open **IAM > Users**.
2. Open `session10-github-actions`.
3. Open **Security credentials**.
4. Create an access key.
5. Copy the access key ID and secret access key.

## 4. Configure GitHub

Open **GitHub > Settings > Secrets and variables > Actions**.

Add these repository secrets:

- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`

Add this repository variable:

- `EC2_INSTANCE_ID`

Get the variable's value:

```bash
terraform output -raw ec2_instance_id
```

## 5. Run CI and CD

After configuring AWS and GitHub, create an empty commit to start the workflow:

```bash
git commit --allow-empty -m "Run SSM deployment"
git push
```

Every push to `ssm-deployment` runs the tests, builds and pushes the image to
ECR, then sends the deployment command to EC2 through SSM. These workflows do
not run for pull requests or changes to `main`.

## 6. Open the Application

Get the URL:

```bash
terraform output -raw application_url
```

Open that URL in a browser. The page displays:

```text
Hello from Session 10! This application was deployed to EC2 using SSM.
```

## Destroy the Infrastructure

```bash
terraform destroy
```

Terraform also deletes the CI IAM user's access key.

