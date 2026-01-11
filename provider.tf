terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.27.0"
    }
  }
  backend "s3" {
    bucket  = "cloudforgex-terraform-states"
    region  = "us-east-1"
    key     = "development/observability/terraform.tfstate"
    encrypt = true
  }
}

provider "aws" {
  region  = "us-east-1"
  profile = "tao-test"
}
