output "s3_bucket_name" {
  description = "Name of the S3 bucket hosting the app"
  value       = aws_s3_bucket.app.id
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = aws_cloudfront_distribution.app.id
}

output "cloudfront_domain_name" {
  description = "CloudFront distribution domain name"
  value       = aws_cloudfront_distribution.app.domain_name
}

output "app_url" {
  description = "URL to access the app"
  value       = "https://${var.domain_name}"
}

output "hosted_zone_name_servers" {
  description = "Name servers for the hosted zone"
  value       = aws_route53_zone.main.name_servers
}
