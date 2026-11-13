# 1. Fetch GitHub's OIDC certificate thumbprint dynamically
data "tls_certificate" "github" {
  url = "https://token.actions.githubusercontent.com/.well-known/openid-configuration"
}

# 2. Register GitHub as a trusted OIDC Identity Provider in AWS
resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.github.certificates[0].sha1_fingerprint]
}

# 3. Define the trust policy using the data block (Industry Standard)
data "aws_iam_policy_document" "github_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      # Strictly limit access to only your specific application repositories
      values = [
        "repo:srshyam/spring-petclinic-rest:*",
        "repo:srshyam/spring-petclinic-angular:*",
        "repo:srshyam/aws-cicd:*"
      ]
    }
  }
}

# 4. Create the IAM Role for GitHub Actions to assume
resource "aws_iam_role" "github_actions_ecr_role" {
  name               = "github-actions-ecr-role"
  assume_role_policy = data.aws_iam_policy_document.github_assume_role.json
}

# 5. Grant the role permission to push images to ECR
resource "aws_iam_role_policy_attachment" "github_actions_ecr_policy" {
  role       = aws_iam_role.github_actions_ecr_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
}

# 6. Output the Role ARN needed for the GitHub Actions workflow secrets
output "github_actions_role_arn" {
  value       = aws_iam_role.github_actions_ecr_role.arn
  description = "The IAM Role ARN to save as AWS_ROLE_ARN in GitHub Secrets"
}