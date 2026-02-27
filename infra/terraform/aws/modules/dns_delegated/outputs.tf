output "route53_zone_id" {
  description = "The Route 53 hosted zone ID for the subdomain"
  value       = aws_route53_zone.this.zone_id
}

output "route53_zone_name" {
  description = "The Route 53 hosted zone name (FQDN of the subdomain)"
  value       = aws_route53_zone.this.name
}

output "route53_name_servers" {
  description = "The Route 53 name servers for the subdomain hosted zone (register these in the parent dns_root module's subdomain_delegations)"
  value       = aws_route53_zone.this.name_servers
}
