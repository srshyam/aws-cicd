# 1. ECR Repository for the Java REST Backend
resource "aws_ecr_repository" "petclinic_rest" {
  name                 = "petclinic-rest"
  image_tag_mutability = "MUTABLE" # Allows overwriting tags like 'latest' if needed
  force_delete         = true      # Allows Terraform to destroy the repo even if it contains images

  image_scanning_configuration {
    scan_on_push = true            # Automatically scans for vulnerabilities on upload
  }
}

# 2. ECR Repository for the Angular Frontend
resource "aws_ecr_repository" "petclinic_angular" {
  name                 = "petclinic-angular"
  image_tag_mutability = "MUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }
}

# Outputs to use in your GitHub Actions pipeline
output "ecr_repository_rest_url" {
  value = aws_ecr_repository.petclinic_rest.repository_url
}

output "ecr_repository_angular_url" {
  value = aws_ecr_repository.petclinic_angular.repository_url
}