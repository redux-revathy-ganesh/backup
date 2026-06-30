# --- VPC 1: Management (Bastion) ---
module "vpc_management" {
  source         = "./modules/network"
  name           = "acumed-management-vpc"
  cidr           = "10.10.0.0/16"
  azs            = ["us-west-2a", "us-west-2b"]
  public_subnets = ["10.10.0.0/24", "10.10.1.0/24"]
  # No private subnets needed — bastion only lives in public subnet
  enable_nat_gateway = false
  tags               = { Name = "acumed-management", Environment = "management" }
}

# --- VPC 2: Development ---
module "vpc_dev" {
  source         = "./modules/network"
  name           = "acumed-dev-vpc"
  cidr           = "10.20.0.0/16"
  azs            = ["us-west-2a"]
  public_subnets = ["10.20.0.0/24"]
  # dev.acumed.net runs as a single public-subnet instance with its own EIP
  enable_nat_gateway = false
  tags               = { Name = "acumed-dev", Environment = "development" }
}

# --- VPC 3: Production ---
module "vpc_prod" {
  source         = "./modules/network"
  name           = "acumed-prod-vpc"
  cidr           = "10.30.0.0/16"
  azs            = ["us-west-2a", "us-west-2b", "us-west-2c"]
  public_subnets = ["10.30.0.0/24", "10.30.1.0/24", "10.30.2.0/24"]
  # evs2, agt2, agt3 — 3 prod servers, one subnet per AZ for spread
  enable_nat_gateway = false
  tags               = { Name = "acumed-prod", Environment = "production" }
}

# --- VPC Peering: Management -> Dev, Management -> Prod ---
# Bastion in Management VPC needs SSH reachability to instances in Dev/Prod
resource "aws_vpc_peering_connection" "mgmt_dev" {
  vpc_id      = module.vpc_management.vpc_id
  peer_vpc_id = module.vpc_dev.vpc_id
  auto_accept = true
  tags        = { Name = "mgmt-to-dev-peering" }
}

resource "aws_vpc_peering_connection" "mgmt_prod" {
  vpc_id      = module.vpc_management.vpc_id
  peer_vpc_id = module.vpc_prod.vpc_id
  auto_accept = true
  tags        = { Name = "mgmt-to-prod-peering" }
}

# --- IAM Role for EC2 instances (bastion + servers) ---
resource "aws_iam_role" "ec2_role" {
  name = "acumed-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = { Name = "acumed-ec2-role" }
}

# SSM access — lets you manage/patch instances without opening more SSH paths than the bastion
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# CloudWatch agent — for monitoring as called out in your requirements
resource "aws_iam_role_policy_attachment" "cloudwatch" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# Backup access — for the "backups configured from new account" requirement
resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_iam_instance_profile" "ec2_profile" {
  name = "acumed-ec2-instance-profile"
  role = aws_iam_role.ec2_role.name
}
