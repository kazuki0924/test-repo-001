# Terraform Route53 Resource Dependencies

## Overview

This diagram shows the dependency relationships between Route53 resources and their connected
infrastructure in the `aws/modules/wip` Terraform module.

Arrows indicate "depends on" relationships (resource at the arrow tail depends on the resource at the arrow head).

## Dependency Diagram

```mermaid
flowchart TB
    %% -------------------------------------------------------------------------
    %% Inputs
    %% -------------------------------------------------------------------------
    var_domain["var.domain_name"]

    %% -------------------------------------------------------------------------
    %% Route53
    %% -------------------------------------------------------------------------
    subgraph route53["Route53 (12_route53.tf)"]
        r53_zone["data.aws_route53_zone.primary\n(Hosted Zone Lookup)"]
        r53_cf_apex["aws_route53_record.cloudfront_dns\n(A record – apex domain)"]
        r53_cf_www["aws_route53_record.cloudfront_dns_www\n(A record – www subdomain)"]
    end

    %% -------------------------------------------------------------------------
    %% ACM
    %% -------------------------------------------------------------------------
    subgraph acm["ACM (11_acm.tf)"]
        acm_cert["aws_acm_certificate.cert\n(SSL/TLS Certificate)"]
        r53_cert_val["aws_route53_record.cert_validation\n(DNS Validation Records)"]
        acm_val["aws_acm_certificate_validation.cert\n(Certificate Validation)"]
    end

    %% -------------------------------------------------------------------------
    %% CloudFront
    %% -------------------------------------------------------------------------
    subgraph cloudfront["CloudFront (08_cloudfront.tf)"]
        cf_oac["aws_cloudfront_origin_access_control\n.nextjs_static_oac"]
        cf_dist["aws_cloudfront_distribution.main"]
    end

    %% -------------------------------------------------------------------------
    %% Origins
    %% -------------------------------------------------------------------------
    subgraph origins["CloudFront Origins"]
        s3_static["aws_s3_bucket.nextjs_static\n(S3 – Static Assets)"]
        s3_logs["aws_s3_bucket.cloudfront_logs\n(S3 – Access Logs)"]
        alb["aws_lb.main\n(Application Load Balancer)"]
    end

    %% -------------------------------------------------------------------------
    %% Security
    %% -------------------------------------------------------------------------
    subgraph security["Security (16_waf.tf / 17_shield.tf)"]
        waf["aws_wafv2_web_acl.web_app_waf\n(WAF Web ACL)"]
        shield_cf["aws_shield_protection\n.cloudfront_protection"]
        shield_alb["aws_shield_protection\n.alb_protection"]
    end

    %% =========================================================================
    %% Dependency edges
    %% =========================================================================

    %% var.domain_name feeds into zone lookup and certificate
    var_domain --> r53_zone
    var_domain --> acm_cert

    %% Route53 zone lookup feeds all Route53 records
    r53_zone --> r53_cf_apex
    r53_zone --> r53_cf_www
    r53_zone --> r53_cert_val

    %% ACM certificate feeds validation records and validation resource
    acm_cert --> r53_cert_val
    acm_cert --> acm_val

    %% Route53 validation records feed the validation resource
    r53_cert_val --> acm_val

    %% Validated certificate feeds CloudFront viewer_certificate
    acm_val --> cf_dist

    %% Origins feed CloudFront distribution
    s3_static --> cf_dist
    s3_logs --> cf_dist
    alb --> cf_dist
    cf_oac --> cf_dist

    %% CloudFront distribution feeds Route53 alias records
    cf_dist --> r53_cf_apex
    cf_dist --> r53_cf_www

    %% Security depends on CloudFront / ALB
    cf_dist --> shield_cf
    alb --> shield_alb
    waf -.->|web_acl_id| cf_dist

    %% =========================================================================
    %% Styles
    %% =========================================================================
    classDef route53Style fill:#4051b5,color:#fff,stroke:#2d3a8c
    classDef acmStyle fill:#7b2d8b,color:#fff,stroke:#5a1f68
    classDef cfStyle fill:#d4530a,color:#fff,stroke:#a83f08
    classDef originStyle fill:#1a7f37,color:#fff,stroke:#116329
    classDef securityStyle fill:#b5280f,color:#fff,stroke:#8c1d0b
    classDef inputStyle fill:#555,color:#fff,stroke:#333

    class r53_zone,r53_cf_apex,r53_cf_www route53Style
    class acm_cert,r53_cert_val,acm_val acmStyle
    class cf_oac,cf_dist cfStyle
    class s3_static,s3_logs,alb originStyle
    class waf,shield_cf,shield_alb securityStyle
    class var_domain inputStyle
```

## Resource Reference

| Resource | File | Description |
|----------|------|-------------|
| `data.aws_route53_zone.primary` | `12_route53.tf` | Looks up the existing public hosted zone by `var.domain_name` |
| `aws_route53_record.cloudfront_dns` | `12_route53.tf` | A-record alias for apex domain pointing to CloudFront |
| `aws_route53_record.cloudfront_dns_www` | `12_route53.tf` | A-record alias for `www` subdomain pointing to CloudFront |
| `aws_route53_record.cert_validation` | `11_acm.tf` | CNAME records for ACM DNS validation (`for_each`) |
| `aws_acm_certificate.cert` | `11_acm.tf` | SSL/TLS certificate for domain + wildcard SAN |
| `aws_acm_certificate_validation.cert` | `11_acm.tf` | Waits for DNS validation to complete |
| `aws_cloudfront_distribution.main` | `08_cloudfront.tf` | CDN distribution with S3 and ALB origins |
| `aws_shield_protection.cloudfront_protection` | `17_shield.tf` | Shield Advanced DDoS protection for CloudFront |
| `aws_shield_protection.alb_protection` | `17_shield.tf` | Shield Advanced DDoS protection for ALB |
| `aws_wafv2_web_acl.web_app_waf` | `16_waf.tf` | WAF Web ACL associated with CloudFront |
