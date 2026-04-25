terraform {
  backend "s3" {
    bucket         = "task-api-tfstate-308094865240"
    key            = "prod/terraform.tfstate"
    region         = "ap-northeast-1"
    dynamodb_table = "task-api-tfstate-lock"
    encrypt        = true
  }
}
