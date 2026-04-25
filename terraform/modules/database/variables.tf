variable "name_prefix" {
  type = string
}

variable "common_tags" {
  type = map(string)
}

variable "private_rds_subnet_ids" {
  type = list(string)
}

variable "sg_rds_id" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "db_instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "db_name" {
  type    = string
  default = "taskdb"
}

variable "db_username" {
  type    = string
  default = "root"
}
