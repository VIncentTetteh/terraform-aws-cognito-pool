# terraform-aws-cognito-pool

A highly customizable Terraform module for creating and managing AWS Cognito User Pools, User Pool Clients, Identity Providers, KMS encryption, and CloudWatch logging. This module supports advanced security, compliance (PCI-DSS, CIS), and flexible configuration for enterprise workloads.

---

## Features

- **Cognito User Pool** with customizable schema, password policy, MFA, device configuration, and advanced security.
- **User Pool Clients** with OAuth, callback/logout URLs, analytics, and more.
- **Identity Providers** (OIDC, SAML) support.
- **KMS Encryption** for Cognito secrets (optional).
- **CloudWatch Log Group** for Cognito logs (optional).
- **SES/SMS/Email configuration** for notifications.
- **Tagging** for all resources.
- **Deletion protection** and compliance options.

---

## Usage

```hcl
module "cognito_pool" {
  source = "git::https://github.com/your-org/terraform-aws-cognito-pool.git?ref=main"

  user_pool_name = "my-app-user-pool"
  tags = {
    Environment = "dev"
    Project     = "my-app"
  }

  # Enable KMS encryption for Cognito
  enable_kms_encryption = true
  kms_deletion_window   = 7

  # Password policy
  password_policy = {
    minimum_length    = 12
    require_lowercase = true
    require_numbers   = true
    require_symbols   = true
    require_uppercase = true
  }

  # MFA configuration
  mfa_configuration = "ON"
  enable_software_token_mfa = true

  # User attributes schema
  user_attributes = [
    {
      name                     = "email"
      attribute_data_type      = "String"
      developer_only_attribute = false
      mutable                  = true
      required                 = true
      string_attribute_constraints = {
        min_length = 5
        max_length = 50
      }
    }
  ]

  # User pool clients
  user_pool_clients = [
    {
      name                              = "web-client"
      access_token_validity             = 60
      id_token_validity                 = 60
      refresh_token_validity            = 30
      token_validity_units = {
        access_token  = "minutes"
        id_token      = "minutes"
        refresh_token = "days"
      }
      explicit_auth_flows               = ["ALLOW_USER_PASSWORD_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"]
      callback_urls                     = ["https://myapp.example.com/callback"]
      logout_urls                       = ["https://myapp.example.com/logout"]
      allowed_oauth_flows               = ["code"]
      allowed_oauth_flows_user_pool_client = true
      allowed_oauth_scopes              = ["email", "openid", "profile"]
      supported_identity_providers      = ["COGNITO"]
      generate_secret                   = false
      prevent_user_existence_errors     = "ENABLED"
      enable_token_revocation           = true
      enable_propagate_additional_user_context_data = false
      read_attributes                   = ["email"]
      write_attributes                  = ["email"]
    }
  ]

  # Identity providers (optional)
  identity_providers = {
    saml = []
    oidc = []
  }

  # Email configuration (optional)
  email_configuration = {
    configuration_set      = "my-ses-config-set"
    email_sending_account  = "DEVELOPER"
    from_email_address     = "noreply@myapp.example.com"
    reply_to_email_address = "support@myapp.example.com"
    source_arn             = "arn:aws:ses:us-east-1:123456789012:identity/myapp.example.com"
  }

  # Enable logging
  enable_logging     = true
  log_retention_days = 30

  # Deletion protection
  deletion_protection = true
}
```

## Outputs
user_pool_id – Cognito User Pool ID
user_pool_arn – Cognito User Pool ARN
user_pool_domain – Cognito User Pool Domain (if created)
user_pool_client_ids – List of User Pool Client IDs
user_pool_client_secrets – List of User Pool Client Secrets (if generated)
kms_key_arn – KMS Key ARN (if enabled)
cloudwatch_log_group_arn – CloudWatch Log Group ARN (if enabled)

## Requirements
Terraform >= 1.0
AWS Provider >= 5.0

## Notes
Remove any unsupported attributes (e.g., temporary_password_validity_days from password_policy).
