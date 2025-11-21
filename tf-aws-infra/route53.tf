# Route 53 Record for the current profile 
resource "aws_route53_record" "environment_record" {
  zone_id = var.profile_hosted_zone_id
  name    = var.profile_domain_name
  type    = "A"
  alias {
    name                   = aws_lb.webapp_lb.dns_name
    zone_id                = aws_lb.webapp_lb.zone_id
    evaluate_target_health = true
  }
}
