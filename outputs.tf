output "ec2-public-ip" {
  description = "Public IP address for observability instance"
  value       = aws_instance.observability-instance.public_ip
}

output "practice-vm-public-ip" {
  description = "Public IP address for observe practice instance"
  value       = aws_instance.observe-practice-vm.public_ip
}

output "ec2-public-dns" {
  description = "Public DNS for observability instance"
  value       = aws_instance.observability-instance.public_dns
}

output "practice-vm-public-dns" {
  description = "Public DNS for observe practice instance"
  value       = aws_instance.observe-practice-vm.public_dns
}
