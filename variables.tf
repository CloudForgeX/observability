variable "admin_ip" {
  type = string
}

variable "instance_type" {
  type = map(string)
  default = {
    "DEV"  = "t3.micro"
    "QA"   = "t3.micro"
    "PROD" = "t3.micro"
  }
}

variable "environment" {
  type = map(string)
  default = {
    "DEV"  = "DEV-ENV"
    "QA"   = "QA-ENV"
    "PROD" = "PROD-ENV"
  }
}

variable "private_key" {}
