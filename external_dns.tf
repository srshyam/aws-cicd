# 1. Least-privilege IAM policy scoped to the configured application domain.
resource "aws_iam_policy" "external_dns_policy" {
  name        = "PetclinicExternalDNSPolicy"
  description = "Policy for External DNS to manage Route53 records for ${var.domain_name}"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "route53:ChangeResourceRecordSets",
          "route53:ListResourceRecordSets"
        ]
        Resource = [
          data.aws_route53_zone.petclinic_domain.arn
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "route53:ListHostedZones",
          "route53:ListTagsForResource",
          "route53:GetChange"
        ]
        Resource = ["*"]
      }
    ]
  })
}

# 2. IAM Role trusting pods.eks.amazonaws.com
resource "aws_iam_role" "external_dns_role" {
  name = "PetclinicExternalDNSRole"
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

# 3. Attach the IAM Policy to the IAM Role
resource "aws_iam_role_policy_attachment" "external_dns_policy_attachment" {
  role       = aws_iam_role.external_dns_role.name
  policy_arn = aws_iam_policy.external_dns_policy.arn
}

#4. Bind the IAM role to Kubernetes Service Account for External DNS (uses existing addon eks-pod-identity-agent from module.eks)
resource "aws_eks_pod_identity_association" "external_dns_association" {
  cluster_name    = var.cluster_name
  role_arn        = aws_iam_role.external_dns_role.arn
  service_account = "external-dns"
  namespace       = "kube-system"
  depends_on      = [module.eks]
}

#5. Deploy External DNS using Helm chart with the IAM role association
resource "helm_release" "external_dns" {
  name       = "external-dns"
  repository = "https://kubernetes-sigs.github.io/external-dns/"
  chart      = "external-dns"
  version    = "1.24.0"
  namespace  = "kube-system"

  set = [
    {
      name  = "provider.name"
      value = "aws"
    },
    {
      name  = "domainFilters[0]"
      value = var.domain_name
    },
    {
      name  = "policy"
      value = "sync"
    },
    {
      name  = "registry"
      value = "txt"
    },
    {
      name  = "txtOwnerId"
      value = var.cluster_name
    },
    {
      name  = "serviceAccount.name"
      value = "external-dns"
    },
    {
      name  = "sources[0]"
      value = "ingress"
    },
    {
      name  = "triggerLoopOnEvent"
      value = "true"
    }
  ]

  depends_on = [
    aws_eks_pod_identity_association.external_dns_association,
    aws_iam_role_policy_attachment.external_dns_policy_attachment
  ]

}