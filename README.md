# Session 10: Deploy to EC2 with SSH

This branch uses GitHub-hosted runners for CI and SSH for deployment. Its
workflows run only when manually started from the `ssh-deployment` branch.
Do not merge this branch into `main`.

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

## 2. Create the SSH Key

```bash
ssh-keygen \
  -t ed25519 \
  -f ~/.ssh/session10-deployment \
  -N "" \
  -C session10-deployment

cat ~/.ssh/session10-deployment.pub
```

Copy the displayed public key.

## 3. Configure and Apply Terraform

Create `terraform/terraform.tfvars`:

```hcl
ssh_public_key = "PASTE_THE_PUBLIC_KEY_HERE"
```

Apply the infrastructure:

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

Terraform creates EC2, ECR, the SSH key pair, IAM permissions, and a security
group. Port 22 is open because GitHub-hosted runner addresses can change.

## 4. Create the CI IAM User

In the AWS console:

1. Open **IAM > Users**.
2. Create `session10-github-actions`.
3. Attach the `session10-github-actions` policy created by Terraform.
4. Open **Security credentials**.
5. Create an access key.
6. Copy the access key ID and secret access key.

## 5. Configure the GitHub Branch

Open **GitHub > Settings > Secrets and variables > Actions**.

Add these repository secrets:

- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `EC2_SSH_PRIVATE_KEY`

Display the private key and copy its complete contents into
`EC2_SSH_PRIVATE_KEY`:

```bash
cat ~/.ssh/session10-deployment
```

Add this repository variable:

- `EC2_HOST`

Get its value:

```bash
terraform output -raw ec2_public_ip
```

## 6. Run CI and CD

1. Open **GitHub > Actions > SSH Deployment CI**.
2. Select **Run workflow**.
3. Choose the `ssh-deployment` branch.
4. Select **Run workflow**.

CI runs tests on a GitHub-hosted VM, builds the image, and pushes it to ECR.
After CI succeeds, CD connects to EC2 with SSH, pulls the image, and starts the
container.

The workflows do not run for pull requests or changes to `main`.

## 7. Verify the Application

```bash
APPLICATION_URL="$(terraform output -raw application_url)"
curl "$APPLICATION_URL/"
curl "$APPLICATION_URL/health"
```

## Destroy the Infrastructure

Delete the IAM user's access key, detach the policy, and delete the IAM user.
Then run:

```bash
terraform destroy
```

