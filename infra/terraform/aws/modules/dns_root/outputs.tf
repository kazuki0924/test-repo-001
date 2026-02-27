output "route53_zone_id" {
  description = "The Route 53 hosted zone ID for the primary domain"
  value       = aws_route53_zone.this.zone_id
}

output "route53_zone_name" {
  description = "The Route 53 hosted zone name"
  value       = aws_route53_zone.this.name
}

output "route53_name_servers" {
  description = "The Route 53 name servers for the hosted zone (to be set at the domain registrar)"
  value       = aws_route53_zone.this.name_servers
}
