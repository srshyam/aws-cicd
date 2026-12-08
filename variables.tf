variable "aws_region" {
  description = "AWS region for the EKS infrastructure."
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "Name of the EKS cluster."
  type        = string
  default     = "petclinic-eks"
}

variable "github_owner" {
  description = "GitHub owner that hosts the application repositories."
  type        = string
  default     = "srshyam"
}

variable "github_owner_id" {
  description = "Immutable GitHub numeric ID of the repository owner."
  type        = string
  default     = "216756199"
}

variable "github_app_repos" {
  description = "Application repository names mapped to their immutable GitHub numeric IDs."
  type        = map(string)
  default = {
    "spring-petclinic-rest"    = "1290026635"
    "spring-petclinic-angular" = "1290026498"
  }
}

variable "domain_name" {
  description = "Public DNS domain used by the application ingress."
  type        = string
  default     = "shyamdevops.online"
}


variable "gitops_repo_url" {
  description = "GitOps repository URL containing cluster platform and app manifests"
  type        = string
  default     = "https://github.com/srshyam/aws-eks-gitops.git"
}

variable "gitops_revision" {
  description = "Git branch, tag, or commit SHA for ArgoCD bootstrap"
  type        = string
  default     = "petclinic-eks-helm-autoscaling"
}

variable "argocd_apps_chart_version" {
  description = "Helm chart version for argocd-apps"
  type        = string
  default     = "2.0.2"
}