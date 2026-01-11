resource "aws_s3_bucket" "cloudforgex-terraform-states-stage" {
  bucket        = "cloudforgex-terraform-states-stage"
  force_destroy = true
  region        = "us-east-1"
  tags = {
    Name        = "cloudforgex-terraform-states-stage"
    Environment = "Staging"
  }
}
