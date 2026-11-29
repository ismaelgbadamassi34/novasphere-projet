# Secret applicatif de l'environnement, lu par les instances au demarrage
# (chemin attendu par le module : /<project>/<environment>/app-secret).
# value_wo : la valeur est envoyee a AWS mais n'est jamais ecrite
# dans le state ni dans le fichier de plan.
resource "aws_ssm_parameter" "app_secret" {
  name             = "/novasphere/${var.environment}/app-secret"
  description      = "Secret applicatif NovaSphere ${var.environment}"
  type             = "SecureString"
  value_wo         = var.app_secret
  value_wo_version = var.app_secret_version
}


# relance CI
