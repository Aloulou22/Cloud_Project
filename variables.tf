variable "region" {
  description = "AWS region (Academy: us-east-1 or us-west-2 only)"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefix used for all resource names"
  type        = string
  default     = "projet-cloud"
}

variable "key_pair_name" {
  description = "EC2 Key Pair name in your AWS Academy account (default: vockey)"
  type        = string
  default     = "vockey"
}

# ── Database ─────────────────────────────────────────────────
variable "db_username" {
  description = "MySQL admin username"
  type        = string
  default     = "admin"
}

variable "db_password" {
  description = "MySQL admin password (pass with -var or terraform.tfvars)"
  type        = string
  sensitive   = true
}

variable "db_name" {
  description = "MySQL database name"
  type        = string
  default     = "mydatabase"
}

# ── GitHub (private repo support) ────────────────────────────
variable "github_token" {
  description = "GitHub Personal Access Token (for private repos). Leave empty '' for public repos."
  type        = string
  sensitive   = true
  default     = ""
}

variable "github_backend_repo" {
  description = "Full GitHub URL of your backend repo (e.g. github.com/username/backend)"
  type        = string
  # Example: "github.com/fares/projet-cloud-backend"
}

variable "github_frontend_repo" {
  description = "Full GitHub URL of your frontend repo (e.g. github.com/username/frontend)"
  type        = string
  # Example: "github.com/fares/projet-cloud-frontend"
}
