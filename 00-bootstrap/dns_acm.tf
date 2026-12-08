# bootstrap/dns_acm.tf

# 1. Create the public hosted zone for the application domain.
resource "aws_route53_zone" "petclinic_domain" {
  name = var.domain_name

  lifecycle {
    prevent_destroy = false
  }
}

# 2. Create an ACM certificate for the domain and its subdomains.
resource "aws_acm_certificate" "petclinic_domain_cert" {
  domain_name               = var.domain_name
  subject_alternative_names = ["*.${var.domain_name}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

# # 3. Create Route53 DNS Records for ACM Certificate Validation
# resource "aws_route53_record" "petclinic_cert_validation" {
#   for_each = {
#     for dvo in aws_acm_certificate.petclinic_domain_cert.domain_validation_options : dvo.domain_name => {
#       name   = dvo.resource_record_name
#       type   = dvo.resource_record_type
#       record = dvo.resource_record_value
#     }
#   }
#   allow_overwrite = true
#   zone_id         = aws_route53_zone.petclinic_domain.zone_id
#   name            = each.value.name
#   type            = each.value.type
#   ttl             = 60
#   records         = [each.value.record]
# }

# 3. Create Route53 DNS Records for ACM Certificate Validation
resource "aws_route53_record" "petclinic_cert_validation" {
  for_each = toset([var.domain_name, "*.${var.domain_name}"])

  allow_overwrite = true
  zone_id         = aws_route53_zone.petclinic_domain.zone_id
  name = one([
    for dvo in aws_acm_certificate.petclinic_domain_cert.domain_validation_options :
    dvo.resource_record_name if dvo.domain_name == each.key
  ])
  type = one([
    for dvo in aws_acm_certificate.petclinic_domain_cert.domain_validation_options :
    dvo.resource_record_type if dvo.domain_name == each.key
  ])
  records = [one([
    for dvo in aws_acm_certificate.petclinic_domain_cert.domain_validation_options :
    dvo.resource_record_value if dvo.domain_name == each.key
  ])]
  ttl = 60
}

# 4. Wait until ACM verifies the DNS records and issues the certificate.
resource "aws_acm_certificate_validation" "petclinic_domain_cert_validation" {
  certificate_arn         = aws_acm_certificate.petclinic_domain_cert.arn
  validation_record_fqdns = [for record in aws_route53_record.petclinic_cert_validation : record.fqdn]
}