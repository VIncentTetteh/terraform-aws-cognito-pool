# modules/cognito-user-pool/outputs.tf

output "user_pool_id" {
  description = "The ID of the user pool"
  value       = aws_cognito_user_pool.main.id
}

output "user_pool_arn" {
  description = "The ARN of the user pool"
  value       = aws_cognito_user_pool.main.arn
}

output "user_pool_name" {
  description = "The name of the user pool"
  value       = aws_cognito_user_pool.main.name
}

output "user_pool_endpoint" {
  description = "The endpoint name of the user pool"
  value       = aws_cognito_user_pool.main.endpoint
}

output "user_pool_domain" {
  description = "The domain of the user pool"
  value       = var.domain_name != null ? aws_cognito_user_pool_domain.main[0].domain : null
}

output "user_pool_client_ids" {
  description = "The IDs of the user pool clients"
  value       = aws_cognito_user_pool_client.main[*].id
}

output "user_pool_client_secrets" {
  description = "The secrets of the user pool clients"
  value       = aws_cognito_user_pool_client.main[*].client_secret
  sensitive   = true
}

output "kms_key_id" {
  description = "The ID of the KMS key used for encryption"
  value       = var.enable_kms_encryption ? aws_kms_key.cognito_key[0].id : null
}

output "kms_key_arn" {
  description = "The ARN of the KMS key used for encryption"
  value       = var.enable_kms_encryption ? aws_kms_key.cognito_key[0].arn : null
}

output "cloudwatch_log_group_name" {
  description = "The name of the CloudWatch log group"
  value       = var.enable_logging ? aws_cloudwatch_log_group.cognito_logs[0].name : null
}

output "identity_provider_names" {
  description = "Names of configured identity providers"
  value = concat(
    aws_cognito_identity_provider.saml[*].provider_name,
    aws_cognito_identity_provider.oidc[*].provider_name
  )
}