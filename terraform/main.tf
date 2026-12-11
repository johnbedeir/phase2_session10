data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_availability_zones" "available" {
  state = "available"
}

# Some accounts have a default VPC whose default subnets were deleted.
# Create one subnet only when the default VPC contains no existing subnets.
resource "aws_subnet" "fallback" {
  count = length(data.aws_subnets.default.ids) == 0 ? 1 : 0

  vpc_id                  = data.aws_vpc.default.id
  availability_zone       = data.aws_availability_zones.available.names[0]
  cidr_block              = cidrsubnet(data.aws_vpc.default.cidr_block, 8, 0)
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public"
  }
}

locals {
  subnet_id = concat(
    sort(data.aws_subnets.default.ids),
    aws_subnet.fallback[*].id
  )[0]
}

module "ecr" {
  source = "./modules/ecr"

  repository_name = "${var.project_name}-app"
}

module "ec2" {
  source = "./modules/ec2"

  project_name       = var.project_name
  instance_type      = var.instance_type
  vpc_id             = data.aws_vpc.default.id
  subnet_id          = local.subnet_id
  ecr_repository_arn = module.ecr.repository_arn
  user_data = templatefile("${path.module}/user_data.sh", {
    github_repository_url = var.github_repository_url
    github_runner_token   = var.github_runner_token
  })
}
