# modules/cognito-user-pool/variables.tf

variable "user_pool_name" {
  description = "Name of the Cognito User Pool"
  type        = string
}

variable "enable_kms_encryption" {
  description = "Enable KMS encryption for Cognito User Pool"
  type        = bool
  default     = true
}

variable "kms_deletion_window" {
  description = "KMS key deletion window in days"
  type        = number
  default     = 7
  validation {
    condition     = var.kms_deletion_window >= 7 && var.kms_deletion_window <= 30
    error_message = "KMS deletion window must be between 7 and 30 days."
  }
}

variable "admin_create_user_only" {
  description = "Set to true if only the administrator is allowed to create user profiles"
  type        = bool
  default     = false
}

variable "invite_email_message" {
  description = "The message to be sent via email to invite users"
  type        = string
  default     = "Your temporary password is {####}"
}

variable "invite_email_subject" {
  description = "The subject line for the email invitation message"
  type        = string
  default     = "Your temporary password"
}

variable "invite_sms_message" {
  description = "The message to be sent via SMS to invite users"
  type        = string
  default     = "Your temporary password is {####}"
}

variable "temp_password_validity_days" {
  description = "The number of days a temporary password is valid"
  type        = number
  default     = 7
  validation {
    condition     = var.temp_password_validity_days >= 1 && var.temp_password_validity_days <= 365
    error_message = "Temporary password validity must be between 1 and 365 days."
  }
}

variable "alias_attributes" {
  description = "Attributes supported as an alias for this user pool"
  type        = list(string)
  default     = ["email", "preferred_username"]
  validation {
    condition = alltrue([
      for attr in var.alias_attributes : contains(["phone_number", "email", "preferred_username"], attr)
    ])
    error_message = "Alias attributes must be one of: phone_number, email, preferred_username."
  }
}

variable "auto_verified_attributes" {
  description = "The attributes to be auto-verified"
  type        = list(string)
  default     = ["email"]
  validation {
    condition = alltrue([
      for attr in var.auto_verified_attributes : contains(["phone_number", "email"], attr)
    ])
    error_message = "Auto-verified attributes must be either phone_number or email."
  }
}

variable "challenge_required_on_new_device" {
  description = "Indicates whether a challenge is required on a new device"
  type        = bool
  default     = true
}

variable "device_only_remembered_on_user_prompt" {
  description = "If true, a device is only remembered on user prompt"
  type        = bool
  default     = true
}

variable "email_configuration" {
  description = "The Email Configuration"
  type = object({
    configuration_set      = optional(string)
    email_sending_account  = string
    from_email_address     = optional(string)
    reply_to_email_address = optional(string)
    source_arn            = optional(string)
  })
  default = null
}

variable "mfa_configuration" {
  description = "Multi-Factor Authentication (MFA) configuration for the User Pool"
  type        = string
  default     = "OPTIONAL"
  validation {
    condition     = contains(["OFF", "ON", "OPTIONAL"], var.mfa_configuration)
    error_message = "MFA configuration must be OFF, ON, or OPTIONAL."
  }
}

variable "password_policy" {
  description = "Password policy for the user pool"
  type = object({
    minimum_length                   = number
    require_lowercase               = bool
    require_numbers                 = bool
    require_symbols                 = bool
    require_uppercase               = bool
  })
  default = {
    minimum_length                   = 12
    require_lowercase               = true
    require_numbers                 = true
    require_symbols                 = true
    require_uppercase               = true
  }
  validation {
    condition     = var.password_policy.minimum_length >= 8
    error_message = "Password minimum length must be at least 8 characters for compliance."
  }
}

variable "user_attributes" {
  description = "List of user pool schema attributes"
  type = list(object({
    name                     = string
    attribute_data_type      = string
    developer_only_attribute = optional(bool, false)
    mutable                  = optional(bool, true)
    required                 = optional(bool, false)
    number_attribute_constraints = optional(object({
      max_value = optional(number)
      min_value = optional(number)
    }))
    string_attribute_constraints = optional(object({
      max_length = optional(number)
      min_length = optional(number)
    }))
  }))
  default = [
    {
      name                = "email"
      attribute_data_type = "String"
      mutable            = true
      required           = true
      string_attribute_constraints = {
        max_length = 256
        min_length = 1
      }
    },
    {
      name                = "name"
      attribute_data_type = "String"
      mutable            = true
      required           = false
      string_attribute_constraints = {
        max_length = 256
        min_length = 1
      }
    }
  ]
}

variable "sms_configuration" {
  description = "SMS Configuration"
  type = object({
    external_id    = string
    sns_caller_arn = string
    sns_region     = optional(string)
  })
  default = null
}

variable "enable_software_token_mfa" {
  description = "Enable software token MFA configuration"
  type        = bool
  default     = true
}

variable "attributes_require_verification_before_update" {
  description = "A list of attributes requiring verification before update"
  type        = list(string)
  default     = ["email"]
}

variable "advanced_security_mode" {
  description = "The mode for advanced security, can be OFF, AUDIT or ENFORCED"
  type        = string
  default     = "ENFORCED"
  validation {
    condition     = contains(["OFF", "AUDIT", "ENFORCED"], var.advanced_security_mode)
    error_message = "Advanced security mode must be OFF, AUDIT, or ENFORCED."
  }
}

variable "username_case_sensitive" {
  description = "Whether username case sensitivity will be applied for all users in the user pool"
  type        = bool
  default     = false
}

variable "verification_message_template" {
  description = "The verification message templates configuration"
  type = object({
    default_email_option = string
    email_message        = optional(string)
    email_subject        = optional(string)
    sms_message         = optional(string)
  })
  default = {
    default_email_option = "CONFIRM_WITH_CODE"
    email_subject        = "Your verification code"
    email_message        = "Your verification code is {####}"
    sms_message         = "Your verification code is {####}"
  }
}

variable "deletion_protection" {
  description = "When active, DeletionProtection prevents accidental deletion of your user pool"
  type        = string
  default     = "ACTIVE"
  validation {
    condition     = contains(["ACTIVE", "INACTIVE"], var.deletion_protection)
    error_message = "Deletion protection must be ACTIVE or INACTIVE."
  }
}

variable "domain_name" {
  description = "Domain name for the user pool"
  type        = string
  default     = null
}

variable "custom_domain_certificate_arn" {
  description = "The ARN of an ISSUED ACM certificate in us-east-1 for a custom domain"
  type        = string
  default     = null
}

variable "user_pool_clients" {
  description = "List of user pool client configurations"
  type = list(object({
    name                                          = string
    access_token_validity                         = optional(number, 60)
    id_token_validity                            = optional(number, 60)
    refresh_token_validity                       = optional(number, 30)
    token_validity_units = optional(object({
      access_token  = string
      id_token      = string
      refresh_token = string
    }), {
      access_token  = "minutes"
      id_token      = "minutes"
      refresh_token = "days"
    })
    explicit_auth_flows = optional(list(string), [
      "ALLOW_USER_PASSWORD_AUTH",
      "ALLOW_REFRESH_TOKEN_AUTH"
    ])
    callback_urls                                = optional(list(string), [])
    logout_urls                                  = optional(list(string), [])
    allowed_oauth_flows                          = optional(list(string), [])
    allowed_oauth_flows_user_pool_client         = optional(bool, false)
    allowed_oauth_scopes                         = optional(list(string), [])
    supported_identity_providers                 = optional(list(string), ["COGNITO"])
    generate_secret                              = optional(bool, false)
    prevent_user_existence_errors               = optional(string, "ENABLED")
    enable_token_revocation                     = optional(bool, true)
    enable_propagate_additional_user_context_data = optional(bool, false)
    read_attributes                             = optional(list(string), [])
    write_attributes                            = optional(list(string), [])
    analytics_configuration = optional(object({
      application_arn  = optional(string)
      application_id   = optional(string)
      external_id      = optional(string)
      role_arn         = optional(string)
      user_data_shared = optional(bool)
    }))
  }))
  default = [
    {
      name                          = "default-client"
      prevent_user_existence_errors = "ENABLED"
      enable_token_revocation      = true
    }
  ]
}

variable "identity_providers" {
  description = "Identity provider configurations"
  type = object({
    saml = optional(list(object({
      provider_name     = string
      provider_details  = map(string)
      attribute_mapping = optional(map(string), {})
      idp_identifiers   = optional(list(string), [])
    })), [])
    oidc = optional(list(object({
      provider_name     = string
      provider_details  = map(string)
      attribute_mapping = optional(map(string), {})
      idp_identifiers   = optional(list(string), [])
    })), [])
  })
  default = {
    saml = []
    oidc = []
  }
}

variable "enable_logging" {
  description = "Enable CloudWatch logging for Cognito"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Number of days to retain CloudWatch logs"
  type        = number
  default     = 90
  validation {
    condition = contains([
      1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1827, 3653
    ], var.log_retention_days)
    error_message = "Log retention days must be a valid CloudWatch Logs retention value."
  }
}

variable "enable_phone_recovery" {
  description = "Enable phone number as account recovery mechanism"
  type        = bool
  default     = false
}

variable "tags" {
  description = "A map of tags to assign to the resource"
  type        = map(string)
  default     = {}
}