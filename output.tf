output "eks_cluster_name" {
  description = "Name of the EKS cluster."
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "API endpoint of the EKS cluster."
  value       = module.eks.cluster_endpoint
}

output "vpc_id" {
  description = "ID of the VPC hosting the EKS cluster."
  value       = module.vpc.vpc_id
}

output "ecr_repository_rest_url" {
  description = "ECR repository URL for the REST backend."
  value       = aws_ecr_repository.petclinic_rest.repository_url
}

output "ecr_repository_angular_url" {
  description = "ECR repository URL for the Angular frontend."
  value       = aws_ecr_repository.petclinic_angular.repository_url
}

output "github_actions_role_arn" {
  description = "IAM role ARN to configure as AWS_ROLE_ARN in the application repositories."
  value       = aws_iam_role.github_actions_ecr_role.arn
}

output "acm_certificate_arn" {
  description = "ARN of the issued ACM certificate for the application domain."
  value       = data.aws_acm_certificate.petclinic_domain_cert.arn
}
