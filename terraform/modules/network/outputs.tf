output "vpc_id"                  { value = aws_vpc.this.id }
output "public_subnet_ids"       { value = aws_subnet.public[*].id }
output "private_ecs_subnet_ids"  { value = aws_subnet.private_ecs[*].id }
output "private_rds_subnet_ids"  { value = aws_subnet.private_rds[*].id }
output "sg_alb_id"               { value = aws_security_group.alb.id }
output "sg_ecs_id"               { value = aws_security_group.ecs.id }
output "sg_rds_id"               { value = aws_security_group.rds.id }
