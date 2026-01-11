resource "aws_subnet" "observability-public-subnet" {
  vpc_id                  = aws_vpc.observability-vpc.id
  cidr_block              = cidrsubnet(local.vpc_cidr, 8, 0)
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "observability-public-subnet"
  }
}
