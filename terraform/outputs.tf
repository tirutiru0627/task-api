output "ecr_repository_url" {
  description = "ECRリポジトリURL（docker pushに使用）"
  value       = module.app.ecr_repository_url
}

output "alb_dns_name" {
  description = "ALBのDNS名"
  value       = module.app.alb_dns_name
}

output "ecs_cluster_name" {
  description = "ECSクラスター名"
  value       = module.app.ecs_cluster_name
}

output "ecs_service_name" {
  description = "ECSサービス名"
  value       = module.app.ecs_service_name
}

output "db_endpoint" {
  description = "RDSエンドポイント"
  value       = module.database.db_endpoint
}
