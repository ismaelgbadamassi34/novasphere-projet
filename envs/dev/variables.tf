variable "environment" {
  description = "Nom de l'environnement : dev ou prod"
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment doit valoir dev ou prod."
  }
}

variable "instance_type" {
  description = "Taille des instances web"
  type        = string
  default     = "t3.micro"
}


variable "app_secret" {
  description = "Secret applicatif, fourni par TF_VAR_app_secret (secret GitHub en CI)"
  type        = string
  sensitive   = true
  ephemeral   = true
  nullable    = false
}

variable "app_secret_version" {
  description = "Version du secret : a incrementer pour reecrire la valeur"
  type        = number
  default     = 1
}