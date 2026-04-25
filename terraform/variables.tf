variable "aws_region" {
  description = "AWSリージョン"
  type        = string
  default     = "ap-northeast-1"
}

variable "project" {
  description = "プロジェクト名（リソース名・タグに使用）"
  type        = string
  default     = "task-api"
}

variable "environment" {
  description = "環境名（リソース名・タグに使用）"
  type        = string
  default     = "prod"
}

variable "db_password" {
  description = "RDS MySQLのrootパスワード"
  type        = string
  sensitive   = true
}

variable "domain_name" {
  description = "カスタムドメイン名"
  type        = string
  default     = "task-api-06277260.link"
}

variable "acm_certificate_arn" {
  description = "ACM証明書のARN（ap-northeast-1）"
  type        = string
}

variable "db_connection_string" {
  description = "DB接続文字列（Parameter Storeに保存する値）"
  type        = string
  sensitive   = true
}
