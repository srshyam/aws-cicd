# petclinic-eks-terraform/dns_record.tf

data "aws_route53_zone" "petclinic_domain" {
  name         = var.domain_name
  private_zone = false
}

data "aws_acm_certificate" "petclinic_domain_cert" {
  domain      = var.domain_name
  statuses    = ["ISSUED"]
  most_recent = true
}