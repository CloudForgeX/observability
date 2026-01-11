resource "aws_route_table" "observability-route-table" {
  vpc_id = aws_vpc.observability-vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.observability-igw.id
  }

  tags = {
    Name = "observability-route-table"
  }
}

resource "aws_route_table_association" "observability-rt_observability-subnet" {
  subnet_id      = aws_subnet.observability-public-subnet.id
  route_table_id = aws_route_table.observability-route-table.id
}
