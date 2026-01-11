resource "aws_security_group" "observability-sec-group" {
  name        = "observability-sec-group"
  description = "Allow custom ports for prometheus and other observability tools"
  vpc_id      = aws_vpc.observability-vpc.id

  tags = {
    Name = "observability-sec-group"
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh" {
  security_group_id = aws_security_group.observability-sec-group.id
  cidr_ipv4         = "${var.admin_ip}/32"
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "allow_custom_9090" {
  security_group_id = aws_security_group.observability-sec-group.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 9090
  ip_protocol       = "tcp"
  to_port           = 9090
}

resource "aws_vpc_security_group_ingress_rule" "allow_custom_9091" {
  security_group_id = aws_security_group.observability-sec-group.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 9091
  ip_protocol       = "tcp"
  to_port           = 9091
}

resource "aws_vpc_security_group_ingress_rule" "allow_custom_3000" {
  security_group_id = aws_security_group.observability-sec-group.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 3000
  ip_protocol       = "tcp"
  to_port           = 3000
}
resource "aws_vpc_security_group_ingress_rule" "allow_custom_9093" {
  security_group_id = aws_security_group.observability-sec-group.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 9093
  ip_protocol       = "tcp"
  to_port           = 9093
}

resource "aws_vpc_security_group_egress_rule" "allow_all_traffic_ipv4" {
  security_group_id = aws_security_group.observability-sec-group.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}


resource "aws_security_group" "observe-practice-sg" {
  name        = "observe-practice-sg"
  description = "Security group for practice vms"
  vpc_id      = aws_vpc.observability-vpc.id

  tags = {
    Name = "observe-practice-sg"
  }

  depends_on = [aws_instance.observability-instance]
}

resource "aws_vpc_security_group_ingress_rule" "allow_prometheus_to_node_exporter" {
  security_group_id            = aws_security_group.observe-practice-sg.id
  referenced_security_group_id = aws_security_group.observability-sec-group.id
  from_port                    = 9100
  ip_protocol                  = "tcp"
  to_port                      = 9100
}

resource "aws_vpc_security_group_ingress_rule" "allow_admin_to_node_exporter" {
  security_group_id = aws_security_group.observe-practice-sg.id
  cidr_ipv4         = "${var.admin_ip}/32"
  from_port         = 9100
  ip_protocol       = "tcp"
  to_port           = 9100
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh_node_exporter" {
  security_group_id = aws_security_group.observe-practice-sg.id
  cidr_ipv4         = "${var.admin_ip}/32"
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "node_exporter_egress" {
  security_group_id = aws_security_group.observe-practice-sg.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
