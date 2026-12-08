variable "aws_region" {
  description = "AWS region where the DNS and ACM resources are created."
  type        = string
  default     = "us-east-1"
}

variable "domain_name" {
  description = "Public DNS domain for the application."
  type        = string
  default     = "shyamdevops.online"
}
