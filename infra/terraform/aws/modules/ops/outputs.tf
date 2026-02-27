output "iam_password_policy" {
  description = "IAM account password policy configuration"
  value = length(aws_iam_account_password_policy.this) > 0 ? {
    minimum_password_length      = aws_iam_account_password_policy.this[0].minimum_password_length
    require_lowercase_characters = aws_iam_account_password_policy.this[0].require_lowercase_characters
    require_uppercase_characters = aws_iam_account_password_policy.this[0].require_uppercase_characters
    require_numbers              = aws_iam_account_password_policy.this[0].require_numbers
    require_symbols              = aws_iam_account_password_policy.this[0].require_symbols
    max_password_age             = aws_iam_account_password_policy.this[0].max_password_age
    password_reuse_prevention    = aws_iam_account_password_policy.this[0].password_reuse_prevention
  } : null
}

output "iam_mfa_group_name" {
  description = "Name of the IAM group that enforces MFA / MFA強制用IAMグループ名"
  value       = length(aws_iam_group.mfa_enforced) > 0 ? aws_iam_group.mfa_enforced[0].name : null
}

output "iam_mfa_group_arn" {
  description = "ARN of the IAM group that enforces MFA / MFA強制用IAMグループARN"
  value       = length(aws_iam_group.mfa_enforced) > 0 ? aws_iam_group.mfa_enforced[0].arn : null
}

output "cloudtrail_name" {
  description = "Name of the CloudTrail trail"
  value       = length(aws_cloudtrail.this) > 0 ? aws_cloudtrail.this[0].name : null
}

output "cloudtrail_arn" {
  description = "ARN of the CloudTrail trail"
  value       = length(aws_cloudtrail.this) > 0 ? aws_cloudtrail.this[0].arn : null
}

output "cloudtrail_s3_bucket_name" {
  description = "Name of the S3 bucket for CloudTrail logs"
  value       = length(aws_s3_bucket.cloudtrail) > 0 ? aws_s3_bucket.cloudtrail[0].id : null
}

output "config_recorder_name" {
  description = "Name of the AWS Config configuration recorder"
  value       = length(aws_config_configuration_recorder.this) > 0 ? aws_config_configuration_recorder.this[0].name : null
}

output "config_s3_bucket_name" {
  description = "Name of the S3 bucket for AWS Config"
  value       = length(aws_s3_bucket.config) > 0 ? aws_s3_bucket.config[0].id : null
}

output "config_iam_role_arn" {
  description = "ARN of the IAM role for AWS Config"
  value       = length(aws_iam_role.config) > 0 ? aws_iam_role.config[0].arn : null
}

output "guardduty_detector_id" {
  description = "ID of the GuardDuty detector"
  value       = length(aws_guardduty_detector.this) > 0 ? aws_guardduty_detector.this[0].id : null
}

output "guardduty_sns_topic_arn" {
  description = "ARN of the SNS topic for GuardDuty notifications"
  value       = length(aws_sns_topic.guardduty) > 0 ? aws_sns_topic.guardduty[0].arn : null
}

output "budget_name" {
  description = "Name of the AWS budget"
  value       = length(aws_budgets_budget.this) > 0 ? aws_budgets_budget.this[0].name : null
}
