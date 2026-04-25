# VPC
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-vpc" })
}

# Public Subnets (ALB)
resource "aws_subnet" "public" {
  count             = length(var.public_subnet_cidrs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.public_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-public-${count.index}" })
}

# Private Subnets (ECS)
resource "aws_subnet" "private_ecs" {
  count             = length(var.private_ecs_subnet_cidrs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_ecs_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-private-ecs-${count.index}" })
}

# Private Subnets (RDS)
resource "aws_subnet" "private_rds" {
  count             = length(var.private_rds_subnet_cidrs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_rds_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-private-rds-${count.index}" })
}

# Internet Gateway
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-igw" })
}

# Elastic IP for NAT Gateway
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-nat-eip" })
}

# NAT Gateway (AZ-a only, cost optimized)
resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-nat" })

  depends_on = [aws_internet_gateway.this]
}

# Route Table: Public
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-rtb-public" })
}

resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Route Table: Private ECS
resource "aws_route_table" "private_ecs" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-rtb-private-ecs" })
}

resource "aws_route_table_association" "private_ecs" {
  count          = length(aws_subnet.private_ecs)
  subnet_id      = aws_subnet.private_ecs[count.index].id
  route_table_id = aws_route_table.private_ecs.id
}

# Route Table: Private RDS (no internet access)
resource "aws_route_table" "private_rds" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-rtb-private-rds" })
}

resource "aws_route_table_association" "private_rds" {
  count          = length(aws_subnet.private_rds)
  subnet_id      = aws_subnet.private_rds[count.index].id
  route_table_id = aws_route_table.private_rds.id
}

# Security Group: ALB
resource "aws_security_group" "alb" {
  name   = "${var.name_prefix}-sg-alb"
  vpc_id = aws_vpc.this.id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-sg-alb" })
}

# Security Group: ECS
resource "aws_security_group" "ecs" {
  name   = "${var.name_prefix}-sg-ecs"
  vpc_id = aws_vpc.this.id

  ingress {
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-sg-ecs" })
}

# Security Group: RDS
resource "aws_security_group" "rds" {
  name   = "${var.name_prefix}-sg-rds"
  vpc_id = aws_vpc.this.id

  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.ecs.id]
  }

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-sg-rds" })
}
