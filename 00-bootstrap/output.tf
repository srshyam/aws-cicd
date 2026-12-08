output "name_server" {
  description = "Name servers to configure at the domain registrar."
  value       = aws_route53_zone.petclinic_domain.name_servers
}

output "acm_certificate_arn" {
  description = "ARN of the validated ACM certificate for the domain and its subdomains."
  value       = aws_acm_certificate.petclinic_domain_cert.arn
}
