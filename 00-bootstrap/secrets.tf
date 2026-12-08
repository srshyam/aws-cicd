locals {
  petclinic_envs = toset(["dev", "prod"])
}

# Ephemeral secrets for the petclinic application.

ephemeral "random_password" "mysql_app" {
  for_each = local.petclinic_envs
  length   = 24
  special  = false
}

ephemeral "random_password" "mysql_root" {
  for_each = local.petclinic_envs
  length   = 24
  special  = false
}
resource "aws_secretsmanager_secret" "mysql" {
  for_each                = local.petclinic_envs
  name                    = "petclinic/${each.key}/mysql"
  description             = "MySQL credentials for PetClinic ${each.key}"
  recovery_window_in_days = 7
}

# Write-only secret payload: sent to AWS, never written to state file.
resource "aws_secretsmanager_secret_version" "mysql" {
  for_each  = local.petclinic_envs
  secret_id = aws_secretsmanager_secret.mysql[each.key].id
  secret_string_wo = jsonencode({
    MYSQL_USER          = "petclinic"
    MYSQL_PASSWORD      = ephemeral.random_password.mysql_app[each.key].result
    MYSQL_ROOT_PASSWORD = ephemeral.random_password.mysql_root[each.key].result
  })
  secret_string_wo_version = 1

}

# Github App token for the petclinic application.
resource "aws_secretsmanager_secret" "github_app_pem" {
  name                    = "petclinic/github-app-pem"
  description             = "GitHub App private key for Argo CD notifications"
  recovery_window_in_days = 7
}