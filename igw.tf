resource "aws_internet_gateway" "observability-igw" {
  vpc_id = aws_vpc.observability-vpc.id

  tags = {
    Name = "observability-igw"
  }
}
