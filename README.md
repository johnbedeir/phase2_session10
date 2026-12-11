# Session 10: Deploy a Docker Application to AWS

## Goal

Session 9 tested an application, built a Docker image, and pushed it to Docker
Hub. Session 10 uses the same small Flask application but completes a simple
AWS CI/CD pipeline:

1. Terraform creates the AWS infrastructure.
2. GitHub Actions tests the application.
3. CI builds the image and pushes it to Amazon ECR.
4. CD tells the EC2 instance to pull and run that exact image.
5. CD verifies the application's health endpoint.

The project intentionally uses one EC2 instance and one ECR repository so the
complete flow remains easy to understand.

## Architecture

```text
Developer pushes to main
          |
          v
GitHub Actions CI
  - test application
  - build Docker image
  - push latest and sha-COMMIT to ECR
          |
          v
GitHub Actions CD
  - runs directly on EC2
  - docker login, pull, and run
          |
          v
EC2 pulls the sha-COMMIT image from ECR
  - replace the old container
  - expose the application on port 80
  - check /health
```

EC2 is registered as a GitHub self-hosted runner. The `run:` commands in
`cd.yml` therefore execute directly on EC2. SSH and Systems Manager deployment
options are explained later as alternatives.

## Project Structure

```text
Phase2_Session10/
├── .github/
│   └── workflows/
│       ├── ci.yml
│       └── cd.yml
├── terraform/
│   ├── iam.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── user_data.sh
│   ├── variables.tf
│   └── versions.tf
├── tests/
│   └── test_app.py
├── app.py
├── Dockerfile
├── requirements.txt
├── requirements-dev.txt
└── README.md
```

## Resources Created by Terraform

Terraform creates:

- A VPC
- A public subnet
- An internet gateway and route table
- A security group that allows HTTP on port 80
- An encrypted ECR repository with image scanning
- An EC2 instance running Amazon Linux 2023
- An EC2 IAM role that permits ECR pulls
- A least-privilege IAM policy for the GitHub Actions user

The EC2 startup script installs Docker and creates a `github-runner` user. The
CD workflow performs the first and all later deployments.

## Image Tags

CI pushes two tags:

```text
latest
sha-FULL_GIT_COMMIT
```

CD deploys the immutable commit tag, not `latest`. This guarantees that the
image deployed to EC2 matches the Git commit that passed CI.

## Prerequisites

Install:

- Terraform 1.10 or newer
- AWS CLI
- Git
- Docker, only if you want to test or push an image manually

You also need:

- An AWS account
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

From the Session 10 directory:

```bash
cd terraform
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

Review the plan, then enter `yes`.

Display the important values:

```bash
terraform output
```

The outputs include:

- `aws_region`
- `ecr_repository_name`
- `ecr_repository_url`
- `ec2_instance_id`
- `application_url`
- `github_actions_policy_arn`

The application URL will not respond until the first CD deployment completes.

## 3. Register EC2 as a GitHub Runner

The CD commands need to run directly on EC2, so register EC2 as a self-hosted
GitHub Actions runner.

1. In GitHub, open **Settings > Actions > Runners**.
2. Select **New self-hosted runner**.
3. Select **Linux** and **x64**.
4. In AWS, open **EC2 > Instances**, select the instance, and choose
   **Connect > Session Manager > Connect**.
5. Switch to the runner user:

```bash
sudo -u github-runner -H bash
```

6. Run the download commands shown by GitHub.
7. Run GitHub's configuration command and add the `session10` label:

```bash
./config.sh \
  --url https://github.com/YOUR_USERNAME/YOUR_REPOSITORY \
  --token TOKEN_SHOWN_BY_GITHUB \
  --labels session10
```

8. Exit the `github-runner` shell and install the runner as a service:

```bash
exit
cd /home/github-runner/actions-runner
sudo ./svc.sh install github-runner
sudo ./svc.sh start
sudo ./svc.sh status
```

Return to **GitHub > Settings > Actions > Runners**. Continue when the runner
shows **Idle** with the `session10` label.

## 4. Create Credentials for GitHub Actions

Use a dedicated IAM user for this classroom project. Do not use the AWS root
user.

In the AWS console:

1. Open **IAM > Users**.
2. Create a user named `session10-github-actions`.
3. Open the new user and choose **Add permissions**.
4. Choose **Attach policies directly**.
5. Find and attach the `session10-github-actions` policy created by Terraform.
6. Open **Security credentials**.
7. Create an access key for use outside AWS.
8. Copy the access key ID and secret access key.

Terraform intentionally creates the policy but not the access key. Creating an
access key in Terraform would place the secret in Terraform state.

To find the exact policy ARN:

```bash
terraform output -raw github_actions_policy_arn
```

The policy permits this project to:

- Authenticate to ECR
- Push images to this project's ECR repository

The CD workflow does not use these access keys. It runs on EC2 and uses the
EC2 IAM role to pull images.

## 5. Configure the GitHub Repository

Open the GitHub repository and go to:

**Settings > Secrets and variables > Actions**

Under **Secrets**, create:

- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`

Under **Variables**, create:

- `AWS_REGION`
- `ECR_REPOSITORY`

Copy their values from Terraform:

```bash
terraform output -raw aws_region
terraform output -raw ecr_repository_name
```

Secrets contain credentials and are hidden. Variables contain non-sensitive
configuration and can be displayed in GitHub.

## 6. Run the Complete Pipeline

Commit the Session 10 project and push it to `main`:

```bash
git add .
git commit -m "add session 10 AWS deployment"
git push origin main
```

Open the repository's **Actions** page.

The `Application CI` workflow:

1. Installs the Python dependencies.
2. Runs the unit tests.
3. Authenticates to Amazon ECR.
4. Builds the Docker image.
5. Pushes `latest` and `sha-FULL_GIT_COMMIT`.

After CI succeeds, the `Application CD` workflow starts automatically. It:

1. Selects the SHA tag produced by the successful CI run.
2. Selects the self-hosted runner installed on EC2.
3. Logs in to ECR using the EC2 IAM role.
4. Runs `docker pull` directly on EC2.
5. Replaces the old container.
6. Starts the new container on port 80.
7. Checks `/health`.

## 7. Verify the Deployment

From the Terraform directory:

```bash
APPLICATION_URL="$(terraform output -raw application_url)"
curl "$APPLICATION_URL/"
curl "$APPLICATION_URL/health"
```

The root response includes the deployed Git commit:

```json
{
  "message": "Hello from the Session 10 AWS application!",
  "version": "sha-FULL_GIT_COMMIT"
}
```

You can also open the `application_url` value in a browser.

## How CI Pushes an Image to ECR

The CI workflow uses three steps:

1. `configure-aws-credentials` loads the GitHub AWS secrets.
2. `amazon-ecr-login` obtains a temporary Docker login for ECR.
3. `build-push-action` builds and pushes the image.

The resulting image name has this format:

```text
AWS_ACCOUNT_ID.dkr.ecr.AWS_REGION.amazonaws.com/session10-app:sha-GIT_COMMIT
```

The access key does not become part of the Docker image.

## Push an Image to ECR Manually

The workflow normally performs this task. To practice the same process locally,
run these commands from the Session 10 directory.

Get the repository URL:

```bash
ECR_URL="$(terraform -chdir=terraform output -raw ecr_repository_url)"
AWS_REGION="$(terraform -chdir=terraform output -raw aws_region)"
```

Log Docker in to ECR:

```bash
aws ecr get-login-password --region "$AWS_REGION" \
  | docker login \
      --username AWS \
      --password-stdin "${ECR_URL%%/*}"
```

Build, tag, and push:

```bash
docker build \
  --build-arg APP_VERSION=manual \
  --tag "${ECR_URL}:manual" \
  .

docker push "${ECR_URL}:manual"
```

## How Direct CD Works

The CD job selects the runner with these labels:

```yaml
runs-on:
  - self-hosted
  - linux
  - x64
  - session10
```

Because that runner service is installed on EC2, every `run:` command executes
on EC2. The workflow directly runs:

```text
aws ecr get-login-password
docker login
docker pull
docker rm
docker run
curl /health
```

The hosted CI runner needs AWS access-key secrets to push to ECR. The
self-hosted CD runner does not need those secrets because EC2 uses its IAM role
to pull from ECR.

## Alternative 1: Deploy with SSH

SSH runs the same Docker commands remotely from a GitHub-hosted runner.

To use it:

1. Create an EC2 key pair and assign it to the instance.
2. Allow inbound SSH port 22 in the security group.
3. Store the private key in a GitHub secret such as `EC2_SSH_PRIVATE_KEY`.
4. Store the public IP in a GitHub variable such as `EC2_HOST`.
5. Change CD back to `runs-on: ubuntu-latest`.
6. Use an SSH action to run the ECR login, pull, and run commands.

Example:

```yaml
- name: Deploy through SSH
  uses: appleboy/ssh-action@v1
  with:
    host: ${{ vars.EC2_HOST }}
    username: ec2-user
    key: ${{ secrets.EC2_SSH_PRIVATE_KEY }}
    script: |
      aws ecr get-login-password --region us-east-1 |
        docker login --username AWS --password-stdin ECR_REGISTRY
      docker pull ECR_IMAGE
      docker rm --force session10-app || true
      docker run --detach --name session10-app \
        --restart unless-stopped --publish 80:8000 ECR_IMAGE
```

Restrict port 22 as much as possible. Do not expose an SSH private key in the
repository or workflow file.

## Alternative 2: Deploy with Systems Manager

AWS Systems Manager sends commands through the SSM agent, so it does not need
an SSH key or open port 22.

To use it:

1. Keep `AmazonSSMManagedInstanceCore` attached to the EC2 role.
2. Allow the GitHub IAM user to call `ssm:SendCommand` and
   `ssm:GetCommandInvocation`.
3. Change CD to `runs-on: ubuntu-latest`.
4. Configure AWS credentials in CD.
5. Send the Docker commands with `aws ssm send-command`.
6. Wait for the command and check its result.

Example:

```bash
COMMAND_ID="$(aws ssm send-command \
  --instance-ids "$EC2_INSTANCE_ID" \
  --document-name AWS-RunShellScript \
  --parameters 'commands=["docker pull ECR_IMAGE","docker rm --force session10-app || true","docker run --detach --name session10-app --publish 80:8000 ECR_IMAGE"]' \
  --query 'Command.CommandId' \
  --output text)"

aws ssm wait command-executed \
  --command-id "$COMMAND_ID" \
  --instance-id "$EC2_INSTANCE_ID"
```

SSM is safer than opening SSH, but its command packaging makes the workflow
longer.

## Pull Requests

Pull requests targeting `main` run the tests but do not receive AWS credentials
and do not push or deploy an image.

Only a successful CI run for `main` starts CD.

## Troubleshooting

### CI says the AWS credentials are invalid

Confirm that the repository secrets contain the dedicated IAM user's current
access key ID and secret access key. A deleted or inactive access key cannot
authenticate.

### CI says the ECR repository does not exist

Confirm that the `ECR_REPOSITORY` GitHub variable exactly matches:

```bash
terraform -chdir=terraform output -raw ecr_repository_name
```

Also confirm that `AWS_REGION` is the region used by Terraform.

### CD stays queued

Open **GitHub > Settings > Actions > Runners**. Confirm that the EC2 runner is
online and has the `session10` label.

On EC2, check the service:

```bash
cd /home/github-runner/actions-runner
sudo ./svc.sh status
```

### CD cannot pull the ECR image

Check that:

- CI successfully pushed the `sha-FULL_GIT_COMMIT` tag.
- The EC2 role has `AmazonEC2ContainerRegistryReadOnly`.
- The EC2 instance and ECR repository use the same region.

### The workflow succeeds but the page does not open

Check the `Verify the application` step in CD. Also confirm that:

- The security group allows inbound TCP port 80.
- The container is running.
- The application health endpoint returns HTTP 200.

## Run Tests Locally

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install --requirement requirements-dev.txt
python -m pytest --verbose
```

## Destroy the Infrastructure

Before destroying Terraform resources:

1. Remove the self-hosted runner from **GitHub > Settings > Actions > Runners**.
2. Delete the GitHub access key from the IAM user.
3. Detach the `session10-github-actions` policy from that user.
4. Delete the IAM user if it is no longer needed.

Then run:

```bash
terraform -chdir=terraform destroy
```

The ECR repository uses `force_delete = true` for classroom cleanup, so
Terraform can delete it even when it contains images.

## Security and Cost Notes

- The application uses HTTP for simplicity. A production system should use an
  Application Load Balancer and HTTPS.
- Long-lived access keys are used to keep this lesson focused. Production
  GitHub Actions should use AWS OpenID Connect instead.
- Port 22 is not open in the active self-hosted runner design.
- Use self-hosted runners only for trusted workflows and repositories.
- The EC2 metadata service requires IMDSv2.
- EBS storage and ECR are encrypted.
- The container runs as a non-root user.
- ECR image scanning is enabled.
- EC2, EBS, public IPv4 addresses, ECR storage, and data transfer can create
  AWS charges.

## Key Lesson

CI produces a tested, commit-tagged artifact in ECR. CD deploys that exact
artifact to EC2. Terraform creates the infrastructure and IAM permissions,
while GitHub Actions automates the application delivery.
