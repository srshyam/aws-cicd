# Fetch the persistent secrets created by 00-bootstrap
data "aws_secretsmanager_secret" "petclinic_mysql" {
  for_each = toset(["dev", "prod"])
  name     = "petclinic/${each.key}/mysql"
}

data "aws_secretsmanager_secret" "github_app_pem" {
  name = "petclinic/github-app-pem"
}

# Least-privilege IAM policy scoped to the Petclinic database secrets.
resource "aws_iam_policy" "external_secrets_policy" {
  name        = "PetclinicExternalSecretsPolicy"
  description = "Policy for External Secrets to manage AWS Secrets Manager secrets for petclinic environment"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = concat(
          values(data.aws_secretsmanager_secret.petclinic_mysql)[*].arn,
          [data.aws_secretsmanager_secret.github_app_pem.arn],
          [aws_secretsmanager_secret.grafana_admin.arn]
        )
      }
    ]
  })
}

# IAM Role trusting pods.eks.amazonaws.com
resource "aws_iam_role" "external_secrets_role" {
  name = "PetclinicExternalSecretsRole"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "pods.eks.amazonaws.com"
        }
        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
      }
    ]
  })
}

# Attach the IAM Policy to the IAM Role
resource "aws_iam_role_policy_attachment" "external_secrets_policy_attachment" {
  role       = aws_iam_role.external_secrets_role.name
  policy_arn = aws_iam_policy.external_secrets_policy.arn
}

#4. Bind the IAM role to Kubernetes Service Account for External Secrets (uses existing addon eks-pod-identity-agent from module.eks)
resource "aws_eks_pod_identity_association" "external_secrets_association" {
  cluster_name    = var.cluster_name
  role_arn        = aws_iam_role.external_secrets_role.arn
  service_account = "external-secrets"
  namespace       = "external-secrets"
  depends_on      = [module.eks]
}

#5. Deploy External Secrets using Helm chart with the IAM role association
resource "helm_release" "external_secrets" {
  name             = "external-secrets"
  repository       = "https://charts.external-secrets.io"
  chart            = "external-secrets"
  version          = "2.15.0"
  namespace        = "external-secrets"
  create_namespace = true

  set = [
    {
      name  = "installCRDs"
      value = "true"
    },
    {
      name  = "serviceAccount.name"
      value = "external-secrets"
    }
  ]

  depends_on = [
    aws_eks_pod_identity_association.external_secrets_association,
    aws_iam_role_policy_attachment.external_secrets_policy_attachment
  ]

}


resource "random_password" "grafana_admin" {
  length           = 20
  special          = true
  override_special = "!@#%^*()-_=+"
}

resource "aws_secretsmanager_secret" "grafana_admin" {
  name                    = "petclinic/grafana-admin"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "grafana_admin" {
  secret_id     = aws_secretsmanager_secret.grafana_admin.id
  secret_string = jsonencode({
    username = "admin"
    password = random_password.grafana_admin.result
  })

  lifecycle {
    ignore_changes = [secret_string]
  }
}