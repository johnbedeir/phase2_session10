data "aws_vpc" "default" {
  default = true
}

data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_subnet" "fallback" {
  count = 1

  vpc_id                  = data.aws_vpc.default.id
  availability_zone       = data.aws_availability_zones.available.names[0]
  cidr_block              = cidrsubnet(data.aws_vpc.default.cidr_block, 8, 0)
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public"
  }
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
  subnet_id          = aws_subnet.fallback[0].id
  ecr_repository_arn = module.ecr.repository_arn
  user_data = templatefile("${path.module}/user_data.sh", {
    github_repository_url = var.github_repository_url
    github_runner_token   = var.github_runner_token
  })
}
