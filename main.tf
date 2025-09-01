terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

# KMS Key for Cognito encryption
resource "aws_kms_key" "cognito_key" {
  count                   = var.enable_kms_encryption ? 1 : 0
  description             = "KMS key for Cognito User Pool encryption"
  deletion_window_in_days = var.kms_deletion_window
  enable_key_rotation     = true

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow Cognito Service"
        Effect = "Allow"
        Principal = {
          Service = "cognito-idp.amazonaws.com"
        }
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })

  tags = merge(var.tags, {
    Name = "${var.user_pool_name}-kms-key"
  })
}

resource "aws_kms_alias" "cognito_key_alias" {
  count         = var.enable_kms_encryption ? 1 : 0
  name          = "alias/${var.user_pool_name}-cognito-key"
  target_key_id = aws_kms_key.cognito_key[0].key_id
}

# Cognito User Pool
resource "aws_cognito_user_pool" "main" {
  name = var.user_pool_name

  # Account recovery settings - PCI-DSS compliant
  account_recovery_setting {
    recovery_mechanism {
      name     = "verified_email"
      priority = 1
    }
    dynamic "recovery_mechanism" {
      for_each = var.enable_phone_recovery ? [1] : []
      content {
        name     = "verified_phone_number"
        priority = 2
      }
    }
  }

  # Admin create user configuration
  admin_create_user_config {
    allow_admin_create_user_only = var.admin_create_user_only
    
    invite_message_template {
      email_message = var.invite_email_message
      email_subject = var.invite_email_subject
      sms_message   = var.invite_sms_message
    }
    
  }

  # Alias attributes for sign-in
  alias_attributes = var.alias_attributes

  # Auto-verified attributes
  auto_verified_attributes = var.auto_verified_attributes

  # Device configuration for enhanced security
  device_configuration {
    challenge_required_on_new_device      = var.challenge_required_on_new_device
    device_only_remembered_on_user_prompt = var.device_only_remembered_on_user_prompt
  }

  # Email configuration with SES
  dynamic "email_configuration" {
    for_each = var.email_configuration != null ? [var.email_configuration] : []
    content {
      configuration_set      = email_configuration.value.configuration_set
      email_sending_account  = email_configuration.value.email_sending_account
      from_email_address     = email_configuration.value.from_email_address
      reply_to_email_address = email_configuration.value.reply_to_email_address
      source_arn            = email_configuration.value.source_arn
    }
  }

  # MFA Configuration - Required for PCI-DSS compliance
  mfa_configuration = var.mfa_configuration

  # Password policy - CIS and PCI-DSS compliant
  password_policy {
    minimum_length                   = var.password_policy.minimum_length
    require_lowercase               = var.password_policy.require_lowercase
    require_numbers                 = var.password_policy.require_numbers
    require_symbols                 = var.password_policy.require_symbols
    require_uppercase               = var.password_policy.require_uppercase
  }

  # Schema configuration for user attributes
  dynamic "schema" {
    for_each = var.user_attributes
    content {
      name                     = schema.value.name
      attribute_data_type      = schema.value.attribute_data_type
      developer_only_attribute = schema.value.developer_only_attribute
      mutable                  = schema.value.mutable
      required                 = schema.value.required

      dynamic "number_attribute_constraints" {
        for_each = schema.value.attribute_data_type == "Number" && schema.value.number_attribute_constraints != null ? [schema.value.number_attribute_constraints] : []
        content {
          max_value = number_attribute_constraints.value.max_value
          min_value = number_attribute_constraints.value.min_value
        }
      }

      dynamic "string_attribute_constraints" {
        for_each = schema.value.attribute_data_type == "String" && schema.value.string_attribute_constraints != null ? [schema.value.string_attribute_constraints] : []
        content {
          max_length = string_attribute_constraints.value.max_length
          min_length = string_attribute_constraints.value.min_length
        }
      }
    }
  }

  # SMS configuration for MFA
  dynamic "sms_configuration" {
    for_each = var.sms_configuration != null ? [var.sms_configuration] : []
    content {
      external_id    = sms_configuration.value.external_id
      sns_caller_arn = sms_configuration.value.sns_caller_arn
      sns_region     = sms_configuration.value.sns_region
    }
  }

  # Software token MFA configuration
  dynamic "software_token_mfa_configuration" {
    for_each = var.enable_software_token_mfa ? [1] : []
    content {
      enabled = true
    }
  }

  # User attribute update settings
  user_attribute_update_settings {
    attributes_require_verification_before_update = var.attributes_require_verification_before_update
  }

  # User pool add-ons for advanced security
  user_pool_add_ons {
    advanced_security_mode = var.advanced_security_mode
  }

  # Username configuration
  username_configuration {
    case_sensitive = var.username_case_sensitive
  }

  # Verification message template
  verification_message_template {
    default_email_option  = var.verification_message_template.default_email_option
    email_message         = var.verification_message_template.email_message
    email_subject         = var.verification_message_template.email_subject
    sms_message          = var.verification_message_template.sms_message
  }

  # Deletion protection
  deletion_protection = var.deletion_protection

  tags = merge(var.tags, {
    Name = var.user_pool_name
  })
}

# User Pool Domain
resource "aws_cognito_user_pool_domain" "main" {
  count           = var.domain_name != null ? 1 : 0
  domain          = var.domain_name
  certificate_arn = var.custom_domain_certificate_arn
  user_pool_id    = aws_cognito_user_pool.main.id
}

# User Pool Client
resource "aws_cognito_user_pool_client" "main" {
  count        = length(var.user_pool_clients)
  name         = var.user_pool_clients[count.index].name
  user_pool_id = aws_cognito_user_pool.main.id

  # Client settings for security
  access_token_validity                         = var.user_pool_clients[count.index].access_token_validity
  id_token_validity                            = var.user_pool_clients[count.index].id_token_validity
  refresh_token_validity                       = var.user_pool_clients[count.index].refresh_token_validity
  token_validity_units {
    access_token  = var.user_pool_clients[count.index].token_validity_units.access_token
    id_token      = var.user_pool_clients[count.index].token_validity_units.id_token
    refresh_token = var.user_pool_clients[count.index].token_validity_units.refresh_token
  }

  # Authentication flows
  explicit_auth_flows = var.user_pool_clients[count.index].explicit_auth_flows

  # Callback and logout URLs
  callback_urls = var.user_pool_clients[count.index].callback_urls
  logout_urls   = var.user_pool_clients[count.index].logout_urls

  # Allowed OAuth flows and scopes
  allowed_oauth_flows                  = var.user_pool_clients[count.index].allowed_oauth_flows
  allowed_oauth_flows_user_pool_client = var.user_pool_clients[count.index].allowed_oauth_flows_user_pool_client
  allowed_oauth_scopes                = var.user_pool_clients[count.index].allowed_oauth_scopes
  supported_identity_providers        = var.user_pool_clients[count.index].supported_identity_providers

  # Security settings
  generate_secret                      = var.user_pool_clients[count.index].generate_secret
  prevent_user_existence_errors       = var.user_pool_clients[count.index].prevent_user_existence_errors
  enable_token_revocation             = var.user_pool_clients[count.index].enable_token_revocation
  enable_propagate_additional_user_context_data = var.user_pool_clients[count.index].enable_propagate_additional_user_context_data

  # Read and write attributes
  read_attributes  = var.user_pool_clients[count.index].read_attributes
  write_attributes = var.user_pool_clients[count.index].write_attributes

  # Analytics configuration
  dynamic "analytics_configuration" {
    for_each = var.user_pool_clients[count.index].analytics_configuration != null ? [var.user_pool_clients[count.index].analytics_configuration] : []
    content {
      application_arn  = analytics_configuration.value.application_arn
      application_id   = analytics_configuration.value.application_id
      external_id      = analytics_configuration.value.external_id
      role_arn         = analytics_configuration.value.role_arn
      user_data_shared = analytics_configuration.value.user_data_shared
    }
  }
}

# Identity Provider configurations
resource "aws_cognito_identity_provider" "saml" {
  count         = length(var.identity_providers.saml)
  user_pool_id  = aws_cognito_user_pool.main.id
  provider_name = var.identity_providers.saml[count.index].provider_name
  provider_type = "SAML"

  provider_details = var.identity_providers.saml[count.index].provider_details
  attribute_mapping = var.identity_providers.saml[count.index].attribute_mapping
  idp_identifiers   = var.identity_providers.saml[count.index].idp_identifiers
}

resource "aws_cognito_identity_provider" "oidc" {
  count         = length(var.identity_providers.oidc)
  user_pool_id  = aws_cognito_user_pool.main.id
  provider_name = var.identity_providers.oidc[count.index].provider_name
  provider_type = "OIDC"

  provider_details = var.identity_providers.oidc[count.index].provider_details
  attribute_mapping = var.identity_providers.oidc[count.index].attribute_mapping
  idp_identifiers   = var.identity_providers.oidc[count.index].idp_identifiers
}

# CloudWatch Log Group for Cognito logs
resource "aws_cloudwatch_log_group" "cognito_logs" {
  count             = var.enable_logging ? 1 : 0
  name              = "/aws/cognito/${var.user_pool_name}"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.enable_kms_encryption ? aws_kms_key.cognito_key[0].arn : null

  tags = merge(var.tags, {
    Name = "${var.user_pool_name}-logs"
  })
}




