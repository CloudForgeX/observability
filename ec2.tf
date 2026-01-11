resource "aws_instance" "observability-instance" {
  ami               = "ami-08d7aabbb50c2c24e"
  instance_type     = var.instance_type["DEV"]
  availability_zone = "us-east-1a"
  key_name          = "cloudforgex-key-pair-3"
  subnet_id         = aws_subnet.observability-public-subnet.id

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    delete_on_termination = true
  }

  connection {
    host        = self.public_ip
    private_key = file(var.private_key)
    type        = "ssh"
    user        = "ec2-user"
    timeout     = "10m"
  }

  associate_public_ip_address = true

  vpc_security_group_ids = [
    aws_security_group.observability-sec-group.id
  ]

  provisioner "remote-exec" {
    inline = [
      "#!/bin/bash",
      "set -eux",
      "sudo dnf update -y",
      "sudo dnf install -y docker",
      "sudo systemctl enable --now docker",
      "sudo usermod -aG docker ec2-user",
      "sudo mkdir -p /usr/local/lib/docker/cli-plugins",
      "sudo curl -SL https://github.com/docker/compose/releases/latest/download/docker-compose-linux-$(uname -m) -o /usr/local/lib/docker/cli-plugins/docker-compose",
      "sudo chmod +x /usr/local/lib/docker/cli-plugins/docker-compose",
      "mkdir -p /home/ec2-user/monitoring",
      "mkdir -p /home/ec2-user/monitoring/prometheus",
      "mkdir -p /home/ec2-user/monitoring/alertmanager"
    ]
  }

  provisioner "file" {
    source      = "./scripts/docker-compose.yml"
    destination = "/home/ec2-user/monitoring/docker-compose.yml"
  }

  provisioner "file" {
    source      = "./scripts/prometheus.yml"
    destination = "/home/ec2-user/monitoring/prometheus/prometheus.yml"
  }

  provisioner "file" {
    source      = "./scripts/alertmanager.yml"
    destination = "/home/ec2-user/monitoring/alertmanager/alertmanager.yml"
  }

  provisioner "remote-exec" {
    inline = [
      "#!/bin/bash",
      "set -eux",
      "sudo chown -R ec2-user:ec2-user /home/ec2-user/monitoring",
      "sudo chown -R ec2-user:ec2-user /home/ec2-user/.docker || true",
      "cd /home/ec2-user/monitoring",
      "docker compose up -d"
    ]
  }

  tags = {
    Name        = "observability-instance"
    Environment = var.environment["DEV"]
  }
}

# Node Exporter VM
resource "aws_instance" "observe-practice-vm" {
  ami               = "ami-08d7aabbb50c2c24e"
  instance_type     = var.instance_type["DEV"]
  availability_zone = "us-east-1a"
  key_name          = "cloudforgex-key-pair-3"
  subnet_id         = aws_subnet.observability-public-subnet.id

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    delete_on_termination = true
  }

  connection {
    host        = self.public_ip
    private_key = file(var.private_key)
    type        = "ssh"
    user        = "ec2-user"
    timeout     = "10m"
  }

  associate_public_ip_address = true

  vpc_security_group_ids = [
    aws_security_group.observe-practice-sg.id
  ]

  user_data = <<-EOF
    #!/bin/bash
    set -eux

    # 1. Create a dedicated system user for Node Exporter (Security Best Practice)
    useradd --no-create-home --shell /bin/false node_exporter

    # 2. Download and extract the binary
    cd /tmp
    wget https://github.com/prometheus/node_exporter/releases/download/v1.7.0/node_exporter-1.7.0.linux-amd64.tar.gz
    tar -xvf node_exporter-1.7.0.linux-amd64.tar.gz
    
    # 3. Move binary to local bin and set ownership
    cp node_exporter-1.7.0.linux-amd64/node_exporter /usr/local/bin/
    chown node_exporter:node_exporter /usr/local/bin/node_exporter

    # 4. Create Systemd Service File
    cat <<SYSTEMD > /etc/systemd/system/node_exporter.service
    [Unit]
    Description=Node Exporter
    Wants=network-online.target
    After=network-online.target

    [Service]
    User=node_exporter
    Group=node_exporter
    Type=simple
    ExecStart=/usr/local/bin/node_exporter

    [Install]
    WantedBy=multi-user.target
    SYSTEMD

    # 5. Reload, Enable, and Start
    systemctl daemon-reload
    systemctl enable node_exporter
    systemctl start node_exporter
  EOF

  tags = {
    Name        = "observe-practice-vm"
    Environment = var.environment["DEV"]
  }

  depends_on = [aws_instance.observability-instance]
}
