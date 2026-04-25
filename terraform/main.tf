module "network" {
  source      = "./modules/network"
  name_prefix = local.name_prefix
  common_tags = local.common_tags
}

module "app" {
  source      = "./modules/app"
  name_prefix = local.name_prefix
  common_tags = local.common_tags

  vpc_id                 = module.network.vpc_id
  public_subnet_ids      = module.network.public_subnet_ids
  private_ecs_subnet_ids = module.network.private_ecs_subnet_ids
  sg_alb_id              = module.network.sg_alb_id
  sg_ecs_id              = module.network.sg_ecs_id
  acm_certificate_arn    = var.acm_certificate_arn
  db_connection_string   = var.db_connection_string
}

module "database" {
  source      = "./modules/database"
  name_prefix = local.name_prefix
  common_tags = local.common_tags

  private_rds_subnet_ids = module.network.private_rds_subnet_ids
  sg_rds_id              = module.network.sg_rds_id
  db_password            = var.db_password
}
