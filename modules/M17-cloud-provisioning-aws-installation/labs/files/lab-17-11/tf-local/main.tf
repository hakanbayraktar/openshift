# Minimal Terraform configuration: one local file, no cloud provider.
# LAB-17-11 section 2. Copy this directory OUTSIDE the repository before
# running "terraform init" (the lab uses ~/m17/lab-17-11/tf-local).
terraform {
  required_version = ">= 1.5, < 2.0"
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.9"
    }
  }
}

variable "cluster_name" {
  description = "Cluster name used in the generated note"
  type        = string
  default     = "ocp"

  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,19}[a-z0-9])?$", var.cluster_name))
    error_message = "cluster_name must be 1-21 lower-case letters, digits or '-', starting and ending with a letter or digit."
  }
}

resource "local_file" "session_note" {
  filename        = "${path.module}/out/session-note.txt"
  content         = "Cluster ${var.cluster_name}: destroy at the end of the session.\n"
  file_permission = "0600"
}

output "note_path" {
  value = local_file.session_note.filename
}
