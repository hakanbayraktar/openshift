# Account preparation for the M17 AWS labs - READ AND PLAN ONLY.
# LAB-17-11 section 3. Applying this creates a billable Route 53 hosted zone
# and an AWS Budgets budget: "terraform apply" and "terraform destroy" need
# the owner's explicit approval and an approved budget. Never manage
# resources created by openshift-install here.
#
# Copy this directory OUTSIDE the repository before "terraform init" (the
# lab uses ~/m17/lab-17-11/tf-aws). No backend is configured: state would be
# local; it is never committed (.gitignore) and no state exists until apply.
terraform {
  required_version = ">= 1.5, < 2.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      course = "openshift-m17"
      owner  = var.owner
    }
  }
}

variable "region" {
  description = "AWS region for regional API calls, e.g. eu-central-1"
  type        = string

  validation {
    condition     = can(regex("^[a-z]{2}(-gov)?-[a-z]+-[0-9]$", var.region))
    error_message = "region must look like an AWS region code, e.g. eu-central-1."
  }
}

variable "owner" {
  description = "Owner tag value (lower-case letters, digits and '-')"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,62}$", var.owner))
    error_message = "owner must be 1-63 lower-case letters, digits or '-' (the orphan scan relies on it)."
  }
}

variable "base_domain" {
  description = "baseDomain of install-config.yaml, e.g. aws.example.com"
  type        = string

  validation {
    condition     = can(regex("^([a-z0-9]([a-z0-9-]*[a-z0-9])?\\.)+[a-z]{2,63}$", var.base_domain))
    error_message = "base_domain must be a lower-case DNS name without a trailing dot, e.g. aws.example.com."
  }
}

variable "budget_limit" {
  description = "Monthly budget limit in USD, as approved by the owner (no default on purpose)"
  type        = string

  validation {
    condition     = can(regex("^[0-9]+(\\.[0-9]{1,2})?$", var.budget_limit)) && try(tonumber(var.budget_limit) > 0, false)
    error_message = "budget_limit must be a positive amount in USD, e.g. 25 or 25.50."
  }
}

variable "alert_email" {
  description = "E-mail address that receives the budget alert"
  type        = string

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must be an e-mail address."
  }
}

resource "aws_route53_zone" "base" {
  name    = var.base_domain
  comment = "Public zone for OpenShift M17 labs"
}

resource "aws_budgets_budget" "course" {
  name         = "openshift-m17-monthly"
  budget_type  = "COST"
  limit_amount = var.budget_limit
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.alert_email]
  }
}

output "name_servers" {
  description = "Name servers to delegate the base domain to"
  value       = aws_route53_zone.base.name_servers
}
