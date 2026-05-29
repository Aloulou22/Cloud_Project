output "frontend_url" {
  description = "Open this in your browser to see the app"
  value       = "http://${aws_instance.frontend.public_ip}"
}

output "ssh_frontend" {
  description = "SSH command to connect to the frontend EC2 for debugging"
  value       = "ssh -i ${var.key_pair_name}.pem ubuntu@${aws_instance.frontend.public_ip}"
}

output "rds_endpoint" {
  description = "RDS MySQL endpoint (private, used by backend EC2s)"
  value       = aws_db_instance.mysql.address
  sensitive   = true
}

output "alb_dns_name" {
  value = aws_lb.app_alb.dns_name
}

output "backend_url" {
  value = "http://${aws_lb.app_alb.dns_name}/api/users"
}
