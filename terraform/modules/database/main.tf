resource "aws_db_subnet_group" "this" {
  name       = "${var.name_prefix}-rds-subnet-group"
  subnet_ids = var.private_rds_subnet_ids

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-rds-subnet-group" })
}

resource "aws_db_instance" "this" {
  identifier        = "${var.name_prefix}-rds"
  engine            = "mysql"
  engine_version    = "8.4"
  instance_class    = var.db_instance_class
  allocated_storage = 20

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.sg_rds_id]

  multi_az            = true
  skip_final_snapshot = true
  deletion_protection = false

  tags = merge(var.common_tags, { Name = "${var.name_prefix}-rds" })
}
