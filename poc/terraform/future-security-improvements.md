# Future Security Improvements

A prioritized catalog of security improvements for the AWS
infrastructure managed by this project. Each item references
the current state, explains what needs to change, and points
to the relevant files or modules.

- [Future Security Improvements](#future-security-improvements)
  - [Current security posture summary](#current-security-posture-summary)
  - [Priority 1 - Critical](#priority-1---critical)
    - [1.1 Enable AWS CloudTrail](#11-enable-aws-cloudtrail)
    - [1.2 Deploy WAF on CloudFront and ALB](#12-deploy-waf-on-cloudfront-and-alb)
    - [1.3 Add CloudFront security response headers](#13-add-cloudfront-security-response-headers)
    - [1.4 Enforce least-privilege IAM for CI/CD](#14-enforce-least-privilege-iam-for-cicd)
    - [1.5 Enforce HTTPS at the ALB layer](#15-enforce-https-at-the-alb-layer)
  - [Priority 2 - High](#priority-2---high)
    - [2.1 Enable AWS GuardDuty](#21-enable-aws-guardduty)
    - [2.2 Enable AWS Config](#22-enable-aws-config)
    - [2.3 Enable VPC Flow Logs](#23-enable-vpc-flow-logs)
    - [2.4 Enable ALB access logging](#24-enable-alb-access-logging)
    - [2.5 Adopt customer-managed KMS keys](#25-adopt-customer-managed-kms-keys)
    - [2.6 Activate Trivy in CI/CD pipeline](#26-activate-trivy-in-cicd-pipeline)
  - [Priority 3 - Medium](#priority-3---medium)
    - [3.1 Enable AWS Security Hub](#31-enable-aws-security-hub)
    - [3.2 Implement secrets rotation](#32-implement-secrets-rotation)
    - [3.3 Restrict ECR repository access](#33-restrict-ecr-repository-access)
    - [3.4 Harden ECS task definitions](#34-harden-ecs-task-definitions)
    - [3.5 Add Network ACLs](#35-add-network-acls)
    - [3.6 Add VPC endpoints for AWS services](#36-add-vpc-endpoints-for-aws-services)
    - [3.7 Implement CloudFront Functions for edge security](#37-implement-cloudfront-functions-for-edge-security)
  - [Priority 4 - Long-term hardening](#priority-4---long-term-hardening)
    - [4.1 Container image signing and verification](#41-container-image-signing-and-verification)
    - [4.2 Implement S3 Object Lock for critical buckets](#42-implement-s3-object-lock-for-critical-buckets)
    - [4.3 Add dependency and SAST scanning](#43-add-dependency-and-sast-scanning)
    - [4.4 Implement Policy as Code](#44-implement-policy-as-code)
    - [4.5 Enable cross-region disaster recovery](#45-enable-cross-region-disaster-recovery)
    - [4.6 Implement automated incident response](#46-implement-automated-incident-response)
    - [4.7 Restrict egress traffic from ECS tasks](#47-restrict-egress-traffic-from-ecs-tasks)
    - [4.8 Enable Aurora activity streams](#48-enable-aurora-activity-streams)
  - [CI/CD security pipeline improvements](#cicd-security-pipeline-improvements)
  - [Compliance mapping](#compliance-mapping)

## Current security posture summary

What is already in place:

| Area | Status | Details |
| :- | :-: | :- |
| S3 public access block | Done | All public access blocked on every bucket |
| S3 encryption at rest | Done | AES256 (SSE-S3) on all buckets |
| S3 versioning | Done | Enabled on all buckets |
| CloudFront HTTPS | Done | Redirect HTTP to HTTPS, TLSv1.2_2021 minimum |
| CloudFront OAC | Done | Origin Access Control with SigV4 signing |
| VPC subnet isolation | Done | Public / private subnets across 2 AZs |
| Security groups | Done | ALB, ECS, Aurora each scoped to upstream only |
| Aurora encryption | Done | Storage encryption enabled |
| Aurora IAM auth | Done | `iam_database_authentication_enabled = true` |
| Aurora secrets | Done | Master password in AWS Secrets Manager |
| ECR image scanning | Done | Scan-on-push enabled |
| ECS Container Insights | Done | Cluster-level monitoring |
| CloudWatch Logs | Done | ECS and Aurora logs exported |
| GitHub OIDC | Done | No long-lived AWS credentials in CI |
| Pre-commit hooks | Done | `detect-aws-credentials`, `detect-private-key` |
| TFLint | Done | AWS plugin with `deep_check = true` |

What is missing or incomplete:

| Area | Status | Reference |
| :- | :-: | :- |
| CloudTrail | Empty stub | `infra/terraform/aws/modules/tbd/01_cloudtrail.tf` |
| WAF | Empty stub | `infra/terraform/aws/modules/tbd/02_waf.tf` |
| GuardDuty | Empty stub | `infra/terraform/aws/modules/tbd/03_guardduty.tf` |
| AWS Config | Empty stub | `infra/terraform/aws/modules/tbd/04_config.tf` |
| CloudFront security headers | Not configured | Response headers policy commented out |
| ALB HTTPS listener | Not configured | HTTP only (port 80) |
| VPC Flow Logs | Not configured | No network traffic logging |
| ALB access logs | Not configured | No request-level logging |
| Trivy in CI | Commented out | `.pre-commit-config.yaml` line 77 |
| IAM least-privilege | Deferred | `infra/terraform/aws/modules/init/iam.tf` custom policy commented out |
| Permissions boundary | Deferred | `infra/terraform/aws/modules/init/iam.tf` boundary commented out |
| Customer-managed KMS | Not used | All resources use AWS-managed keys |
| Network ACLs | Default only | No explicit NACL rules |
| ECR repository policy | Not configured | No push/pull restrictions |
| ECS task hardening | Not configured | No read-only root filesystem, no resource limits |

---

## Priority 1 - Critical

Items that address missing audit trails, perimeter protection,
or overly broad permissions. These should be resolved first.

### 1.1 Enable AWS CloudTrail

**Current state**: `infra/terraform/aws/modules/tbd/01_cloudtrail.tf`
is an empty file.

**Risk**: Without CloudTrail there is no audit log of API calls.
Incident investigation, compliance audits, and drift detection
are impossible.

**What to implement**:

- Create an organization-level trail that logs all management
  events and optionally data events (S3 object-level, Lambda
  invocations)
- Store logs in a dedicated S3 bucket with:
  - Server-side encryption using a customer-managed KMS key
  - S3 Object Lock in compliance mode to prevent log tampering
  - Lifecycle policy to transition logs to Glacier after 90 days
  - Bucket policy that denies deletion by anyone except a
    break-glass role
- Enable CloudTrail Insights for anomaly detection on write
  API call volume
- Send logs to CloudWatch Logs for real-time metric filters
  and alarms (e.g., root account usage, console sign-in
  without MFA, IAM policy changes)
- Enable log file validation to detect tampering

**Terraform resources**:

```
aws_cloudtrail
aws_s3_bucket                (dedicated log bucket)
aws_kms_key                  (CloudTrail encryption)
aws_cloudwatch_log_group     (CloudTrail log group)
aws_iam_role                 (CloudTrail -> CloudWatch)
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudtrail
- https://docs.aws.amazon.com/awscloudtrail/latest/userguide/cloudtrail-concepts.html

---

### 1.2 Deploy WAF on CloudFront and ALB

**Current state**: `infra/terraform/aws/modules/tbd/02_waf.tf`
is an empty file. CloudFront and ALB have no WAF association.

**Risk**: The application is exposed to OWASP Top 10 attacks
(SQL injection, XSS, request flooding) without any filtering.

**What to implement**:

- Create a WAFv2 Web ACL with the following managed rule groups:
  - `AWSManagedRulesCommonRuleSet` (core OWASP protections)
  - `AWSManagedRulesSQLiRuleSet` (SQL injection)
  - `AWSManagedRulesKnownBadInputsRuleSet` (bad patterns)
  - `AWSManagedRulesAmazonIpReputationList` (malicious IPs)
  - `AWSManagedRulesBotControlRuleSet` (bot management,
    evaluate based on cost)
- Add rate-limiting rules:
  - Global rate limit (e.g., 2000 requests per 5 minutes
    per IP)
  - Stricter limit on authentication endpoints
- Associate the Web ACL with:
  - CloudFront distribution
  - ALB (requires a regional Web ACL in the ALB's region)
- Enable WAF logging to S3 or CloudWatch Logs for analysis
- Create CloudWatch metrics and alarms for blocked requests

**Terraform resources**:

```
aws_wafv2_web_acl
aws_wafv2_web_acl_association  (ALB)
aws_wafv2_web_acl_logging_configuration
aws_cloudwatch_log_group       (WAF logs)
```

> [!NOTE]
> CloudFront WAF ACLs must be created in `us-east-1`.
> ALB WAF ACLs must be created in the ALB's region.

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/wafv2_web_acl
- https://docs.aws.amazon.com/waf/latest/developerguide/aws-managed-rule-groups-list.html

---

### 1.3 Add CloudFront security response headers

**Current state**: The CloudFront distribution does not attach
a response headers policy. Security headers are not sent to
clients.

**Risk**: Missing headers leave the application vulnerable to
clickjacking, MIME sniffing, and XSS attacks. This is flagged
by every web security scanner.

**What to implement**:

- Create an `aws_cloudfront_response_headers_policy` with:

| Header | Value |
| :- | :- |
| `Strict-Transport-Security` | `max-age=63072000; includeSubDomains; preload` |
| `Content-Security-Policy` | Restrict to same-origin scripts, styles, images |
| `X-Content-Type-Options` | `nosniff` |
| `X-Frame-Options` | `DENY` |
| `X-XSS-Protection` | `1; mode=block` |
| `Referrer-Policy` | `strict-origin-when-cross-origin` |
| `Permissions-Policy` | Disable camera, microphone, geolocation |

- Attach the policy to the CloudFront distribution's
  default cache behavior and any additional behaviors
- Adjust CSP values per environment (dev may need
  `unsafe-eval` for hot-reload)

**Terraform resources**:

```
aws_cloudfront_response_headers_policy
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_response_headers_policy
- https://owasp.org/www-project-secure-headers/

---

### 1.4 Enforce least-privilege IAM for CI/CD

**Current state**: The GitHub Actions IAM role
(`infra/terraform/aws/modules/init/iam.tf`) uses
`PowerUserAccess` + `IAMFullAccess` managed policies. Custom
policies and permissions boundaries are commented out.

**Risk**: A compromised GitHub Actions workflow token has
near-administrative access to the AWS account. This violates
the principle of least privilege.

**What to implement**:

- Phase 1 - Permissions boundary:
  - Uncomment and configure the permissions boundary in
    `iam.tf` to cap the maximum permissions
  - Deny actions on critical resources (CloudTrail, GuardDuty,
    Organizations) that CI/CD should never touch
- Phase 2 - Custom policy:
  - Audit actual API calls made by Terraform using CloudTrail
    (requires 1.1 first)
  - Replace `PowerUserAccess` + `IAMFullAccess` with a custom
    policy scoped to only the services and actions Terraform
    needs
  - Use resource-level conditions where possible (e.g.,
    restrict S3 actions to buckets with a specific prefix)
- Phase 3 - Separate roles per workflow:
  - Create separate IAM roles for plan-only (read) and
    apply (write) workflows
  - Restrict the `:sub` claim conditions to specific branches
    (e.g., `main` for apply, `*` for plan)

**Terraform resources**:

```
aws_iam_policy               (custom policy)
aws_iam_role                 (permissions_boundary attribute)
aws_iam_role_policy_attachment
data "aws_iam_policy_document"
```

**References**:
- https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_boundaries.html
- https://docs.github.com/en/actions/security-for-github-actions/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services

---

### 1.5 Enforce HTTPS at the ALB layer

**Current state**: The ALB listener only serves HTTP on port 80
(`infra/terraform/aws/modules/poc/05_alb.tf`). HTTPS termination
relies entirely on CloudFront.

**Risk**: If the ALB is accessed directly (bypassing CloudFront),
traffic is unencrypted. Internal traffic between CloudFront and
the ALB is also unencrypted.

**What to implement**:

- Add an HTTPS listener on port 443 with an ACM certificate
- Redirect the HTTP listener (port 80) to HTTPS
- Configure CloudFront to use HTTPS-only for the origin
  connection (`origin_protocol_policy = "https-only"`)
- Restrict ALB security group ingress to CloudFront managed
  prefix list IPs only (use `com.amazonaws.global.cloudfront.origin-facing`
  managed prefix list), preventing direct ALB access from
  the internet

**Terraform resources**:

```
aws_lb_listener              (HTTPS on 443)
aws_lb_listener              (HTTP 80 -> redirect to 443)
aws_acm_certificate          (ALB certificate)
aws_security_group_rule      (restrict to CloudFront prefix list)
```

**References**:
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/create-https-listener.html
- https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/LocationsOfEdgeServers.html#managed-prefix-list

---

## Priority 2 - High

Items that significantly improve visibility, detection, and
encryption posture.

### 2.1 Enable AWS GuardDuty

**Current state**: `infra/terraform/aws/modules/tbd/03_guardduty.tf`
is an empty file.

**Risk**: No automated threat detection for the AWS account.
Compromised credentials, cryptocurrency mining, and data
exfiltration go undetected.

**What to implement**:

- Enable GuardDuty in all active regions
- Enable optional protection plans:
  - S3 Protection (detects suspicious access patterns)
  - ECS Runtime Monitoring (detects container-level threats)
  - RDS Protection (detects suspicious database logins)
- Configure findings export to S3 for long-term retention
- Create EventBridge rules to route high-severity findings
  to SNS and Slack notifications
- Consider enabling GuardDuty at the organization level
  via a delegated administrator account

**Terraform resources**:

```
aws_guardduty_detector
aws_guardduty_publishing_destination
aws_cloudwatch_event_rule    (GuardDuty finding events)
aws_sns_topic                (alert notifications)
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/guardduty_detector
- https://docs.aws.amazon.com/guardduty/latest/ug/what-is-guardduty.html

---

### 2.2 Enable AWS Config

**Current state**: `infra/terraform/aws/modules/tbd/04_config.tf`
is an empty file.

**Risk**: No continuous compliance monitoring. Configuration
drift (e.g., someone manually opening a security group) goes
undetected.

**What to implement**:

- Enable AWS Config recorder for all supported resource types
- Create a delivery channel to an S3 bucket
- Deploy conformance packs or managed rules, starting with:
  - `s3-bucket-public-read-prohibited`
  - `s3-bucket-server-side-encryption-enabled`
  - `encrypted-volumes`
  - `rds-storage-encrypted`
  - `iam-root-access-key-check`
  - `iam-policy-no-statements-with-admin-access`
  - `vpc-flow-logs-enabled`
  - `cloudtrail-enabled`
  - `restricted-common-ports`
- Set up auto-remediation for critical rules using SSM
  Automation documents where appropriate

**Terraform resources**:

```
aws_config_configuration_recorder
aws_config_delivery_channel
aws_config_config_rule
aws_config_conformance_pack
aws_config_remediation_configuration
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/config_configuration_recorder
- https://docs.aws.amazon.com/config/latest/developerguide/managed-rules-by-aws-config.html

---

### 2.3 Enable VPC Flow Logs

**Current state**: No VPC Flow Logs are configured. Network
traffic is not logged.

**Risk**: Cannot investigate network-level attacks, detect
port scanning, identify data exfiltration, or audit traffic
patterns.

**What to implement**:

- Enable flow logs on the VPC with `traffic_type = "ALL"`
- Send logs to CloudWatch Logs for real-time analysis and
  metric filters
- Additionally export to S3 for long-term retention with a
  lifecycle policy
- Create CloudWatch metric filters for:
  - Rejected traffic spikes
  - Traffic to unexpected ports
  - Large data transfers to external IPs
- Consider using a custom log format to include additional
  fields (`vpc-id`, `subnet-id`, `pkt-srcaddr`, `pkt-dstaddr`)

**Terraform resources**:

```
aws_flow_log
aws_cloudwatch_log_group
aws_iam_role                 (flow log -> CloudWatch)
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/flow_log
- https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs.html

---

### 2.4 Enable ALB access logging

**Current state**: ALB access logs are not configured. No
request-level visibility into traffic patterns.

**Risk**: Cannot investigate application-layer attacks, analyze
traffic patterns, or identify slow/failing requests.

**What to implement**:

- Create a dedicated S3 bucket for ALB access logs with:
  - Bucket policy allowing the ELB service principal to write
  - Lifecycle rules to expire logs after a retention period
  - Server-side encryption
- Enable access logs on the ALB resource
- Consider querying logs with Athena for ad-hoc analysis

**Terraform resources**:

```
aws_lb (access_logs block)
aws_s3_bucket                (ALB log bucket)
aws_s3_bucket_policy         (ELB write permission)
```

**References**:
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/load-balancer-access-logs.html

---

### 2.5 Adopt customer-managed KMS keys

**Current state**: All encryption (S3, Aurora, ECS logs) uses
AWS-managed keys. The `infra/terraform/aws/modules/resource/kms/`
module exists but is not used by the POC modules.

**Risk**: AWS-managed keys do not support:
- Key policy customization (who can use/manage the key)
- Automatic key rotation on a custom schedule
- Cross-account access control
- Audit of key usage via CloudTrail

**What to implement**:

- Create customer-managed KMS keys for:
  - S3 buckets (SSE-KMS instead of SSE-S3)
  - Aurora cluster encryption
  - CloudWatch Logs encryption
  - Secrets Manager encryption
  - CloudTrail log encryption (required for best practice)
- Define key policies that restrict usage to specific
  IAM roles and services
- Enable automatic key rotation (annual)
- Use key aliases for human-readable identification
- Add `prevent_destroy` lifecycle rule on all KMS keys

**Terraform resources**:

```
aws_kms_key
aws_kms_alias
aws_kms_key_policy
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key
- https://docs.aws.amazon.com/kms/latest/developerguide/concepts.html

---

### 2.6 Activate Trivy in CI/CD pipeline

**Current state**: Trivy is fully configured (`trivy.yaml`) but
the pre-commit hook `terraform_trivy` is commented out
(`.pre-commit-config.yaml` line 77). Trivy is not integrated
into GitHub Actions workflows.

**Risk**: Infrastructure-as-code security misconfigurations are
not detected before deployment.

**What to implement**:

- Uncomment `terraform_trivy` in `.pre-commit-config.yaml`
- Add a Trivy scanning step to the Terraform CI GitHub Actions
  workflow:
  - Scan Terraform files with `trivy config .`
  - Scan container images with `trivy image` before pushing
    to ECR
  - Fail the pipeline on HIGH/CRITICAL severity findings
  - Upload results as SARIF to GitHub Security tab
- Create a `.trivyignore` file for documented risk-accepted
  findings (following the style guide pattern with bilingual
  rationale)
- Add Trivy scanning for Dockerfiles and Kubernetes manifests
  if applicable

**References**:
- https://aquasecurity.github.io/trivy/latest/docs/target/filesystem/
- https://github.com/aquasecurity/trivy-action

---

## Priority 3 - Medium

Items that add defense-in-depth layers and reduce the attack
surface.

### 3.1 Enable AWS Security Hub

**What to implement**:

- Enable Security Hub with the following standards:
  - AWS Foundational Security Best Practices
  - CIS AWS Foundations Benchmark
- Integrate with GuardDuty, Config, and IAM Access Analyzer
  findings
- Set up automated notifications for critical/high findings
  via EventBridge and SNS
- Use Security Hub as a centralized dashboard for all
  security findings across services

**Terraform resources**:

```
aws_securityhub_account
aws_securityhub_standards_subscription
aws_securityhub_product_subscription
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/securityhub_account

---

### 3.2 Implement secrets rotation

**Current state**: Aurora master password is managed by AWS
Secrets Manager (`manage_master_user_password = true`), but
no rotation schedule is defined. Application-level secrets
management is not visible in the Terraform configuration.

**What to implement**:

- Configure automatic rotation for the Aurora master password
  with a rotation schedule (e.g., every 30 days)
- Define a secrets management strategy for application-level
  secrets:
  - Store in AWS Secrets Manager with Terraform
  - Use ECS task role to grant read access
  - Implement rotation Lambda functions for secrets that
    support it
- Encrypt all secrets with customer-managed KMS keys
  (see 2.5)

**Terraform resources**:

```
aws_secretsmanager_secret_rotation
aws_lambda_function          (rotation function)
aws_iam_role                 (Lambda execution role)
```

**References**:
- https://docs.aws.amazon.com/secretsmanager/latest/userguide/rotating-secrets.html

---

### 3.3 Restrict ECR repository access

**Current state**: No ECR repository policies are defined.
Any IAM principal with ECR permissions can push and pull
images.

**What to implement**:

- Add an ECR repository policy that:
  - Restricts `ecr:PutImage` to the CI/CD IAM role only
  - Restricts `ecr:GetDownloadUrlForLayer` and
    `ecr:BatchGetImage` to the ECS execution role only
  - Denies access from principals outside the account
- Enable ECR image tag immutability for production
  repositories to prevent tag overwriting
- Configure ECR enhanced scanning (Inspector integration)
  for continuous vulnerability monitoring

**Terraform resources**:

```
aws_ecr_repository_policy
aws_ecr_registry_scanning_configuration
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecr_repository_policy
- https://docs.aws.amazon.com/AmazonECR/latest/userguide/image-scanning-enhanced.html

---

### 3.4 Harden ECS task definitions

**Current state**: ECS task definitions do not enforce container
security best practices.

**What to implement**:

- Set `readonlyRootFilesystem = true` in container definitions
  to prevent writes to the container filesystem
- Explicitly set `user` to a non-root user in container
  definitions
- Add `linuxParameters` with:
  - `capabilities.drop = ["ALL"]` to drop all Linux
    capabilities
  - Add back only the capabilities the application requires
- Configure resource limits (CPU and memory) explicitly in
  the task definition
- Disable `privileged` mode explicitly
- Consider using ECS Exec audit logging for debugging access
  control

**Terraform resources**:

```
aws_ecs_task_definition      (container_definitions JSON)
```

**References**:
- https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task_definition_parameters.html#container_definition_security

---

### 3.5 Add Network ACLs

**Current state**: The VPC uses default Network ACLs which allow
all inbound and outbound traffic.

**What to implement**:

- Create custom NACLs for each subnet tier:
  - **Public subnets**: Allow inbound HTTP/HTTPS, ephemeral
    ports for return traffic; deny everything else
  - **Private subnets (ECS)**: Allow inbound from public subnet
    CIDR on the container port, outbound to NAT gateway CIDR
    and Aurora subnet CIDR
  - **Private subnets (database)**: Allow inbound from ECS
    subnet CIDR on PostgreSQL port only
- NACLs serve as a secondary defense layer behind security
  groups (defense-in-depth)

**Terraform resources**:

```
aws_network_acl
aws_network_acl_rule
aws_network_acl_association
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/network_acl
- https://docs.aws.amazon.com/vpc/latest/userguide/vpc-network-acls.html

---

### 3.6 Add VPC endpoints for AWS services

**Current state**: All AWS API calls from private subnets route
through the NAT gateway to the public internet.

**What to implement**:

- Create VPC interface endpoints for services accessed from
  ECS tasks in private subnets:
  - `com.amazonaws.<region>.ecr.api`
  - `com.amazonaws.<region>.ecr.dkr`
  - `com.amazonaws.<region>.s3` (gateway endpoint)
  - `com.amazonaws.<region>.logs` (CloudWatch Logs)
  - `com.amazonaws.<region>.secretsmanager`
  - `com.amazonaws.<region>.ssm` (if using SSM)
  - `com.amazonaws.<region>.sts` (for OIDC)
- Benefits:
  - Traffic stays within the AWS network (lower latency,
    no data transfer charges through NAT)
  - Can be combined with VPC endpoint policies to restrict
    which resources the endpoint can access
  - Reduces attack surface by eliminating internet-routed
    API calls

**Terraform resources**:

```
aws_vpc_endpoint
aws_vpc_endpoint_policy
aws_security_group           (endpoint SG)
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_endpoint
- https://docs.aws.amazon.com/vpc/latest/privatelink/vpc-endpoints.html

---

### 3.7 Implement CloudFront Functions for edge security

**Current state**: CloudFront Functions are not configured. The
resource is commented out in the POC module.

**What to implement**:

- Create CloudFront Functions for:
  - URL normalization and canonicalization
  - Request validation (reject malformed requests at the edge)
  - Redirect enforcement (www to non-www or vice versa)
  - Geographic restriction logic
- Consider CloudFront KeyValueStore for managing dynamic
  block lists or redirect rules without redeploying

**Terraform resources**:

```
aws_cloudfront_function
aws_cloudfront_key_value_store
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_function
- https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/cloudfront-functions.html

---

## Priority 4 - Long-term hardening

Items that improve supply chain security, resilience, and
operational maturity.

### 4.1 Container image signing and verification

**What to implement**:

- Sign container images using AWS Signer or Sigstore/cosign
  during the CI/CD build step
- Configure ECR to enforce image signature verification
  before deployment
- Add a step in the ECS deployment workflow to verify image
  signatures before updating the service
- Maintain a record of signed image digests for audit purposes

**References**:
- https://docs.aws.amazon.com/signer/latest/developerguide/Welcome.html
- https://docs.sigstore.dev/cosign/overview/

---

### 4.2 Implement S3 Object Lock for critical buckets

**What to implement**:

- Enable S3 Object Lock on buckets that store:
  - CloudTrail logs
  - ALB access logs
  - WAF logs
  - Terraform state files (governance mode to prevent
    accidental deletion)
- Use compliance mode for audit logs to prevent deletion
  by any principal, including the root account
- Set appropriate retention periods per log type

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_object_lock_configuration
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-lock.html

---

### 4.3 Add dependency and SAST scanning

**What to implement**:

- Add dependency vulnerability scanning to CI:
  - `trivy fs .` for filesystem-level scanning
  - GitHub Dependabot or Renovate for automated dependency
    updates
  - License compliance checking (already configured in
    `trivy.yaml` license section)
- Add SAST (Static Application Security Testing):
  - CodeQL or Semgrep for application source code
  - Focus on OWASP Top 10 vulnerability patterns
  - Integrate results into GitHub Security tab

**References**:
- https://docs.github.com/en/code-security/code-scanning/introduction-to-code-scanning
- https://semgrep.dev/docs/

---

### 4.4 Implement Policy as Code

**What to implement**:

- Evaluate and adopt a Policy as Code framework:
  - **OPA (Open Policy Agent)** with Conftest for Terraform
    plan validation
  - **Sentinel** if using Terraform Cloud/Enterprise
  - **AWS Service Control Policies (SCPs)** for organization-
    level guardrails
- Define policies for:
  - All S3 buckets must have encryption enabled
  - All RDS instances must have encryption enabled
  - No security groups with 0.0.0.0/0 on SSH (port 22)
  - All resources must have required tags
  - No IAM policies with `*` on both Action and Resource
- Integrate policy checks into the CI/CD pipeline as a
  gate before `terraform apply`

**References**:
- https://www.openpolicyagent.org/docs/latest/terraform/
- https://www.conftest.dev/

---

### 4.5 Enable cross-region disaster recovery

**What to implement**:

- Configure S3 cross-region replication for critical buckets
  (Terraform state, audit logs)
- Set up Aurora Global Database for cross-region read replicas
  and failover
- Replicate KMS keys to the secondary region
  (`infra/terraform/aws/modules/resource/kms/` already has a
  replica key pattern)
- Create Route 53 health checks and failover routing policies
- Document and test the failover procedure

**References**:
- https://docs.aws.amazon.com/AmazonS3/latest/userguide/replication.html
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/aurora-global-database.html

---

### 4.6 Implement automated incident response

**What to implement**:

- Create EventBridge rules that trigger on:
  - GuardDuty HIGH/CRITICAL findings
  - AWS Config non-compliant resources
  - CloudTrail unauthorized API calls
  - Security Hub critical findings
- Build Lambda-based auto-remediation for common issues:
  - Revoke public S3 bucket access
  - Isolate compromised EC2/ECS instances
  - Disable compromised IAM credentials
  - Quarantine flagged container images
- Send alerts to Slack (existing Slack integration in
  `infra/terraform/slack/`) and PagerDuty
- Document incident response runbooks

**Terraform resources**:

```
aws_cloudwatch_event_rule
aws_cloudwatch_event_target
aws_lambda_function
aws_sns_topic
aws_sns_topic_subscription
```

**References**:
- https://docs.aws.amazon.com/eventbridge/latest/userguide/eb-create-rule.html
- https://docs.aws.amazon.com/guardduty/latest/ug/guardduty_findings_cloudwatch.html

---

### 4.7 Restrict egress traffic from ECS tasks

**Current state**: ECS and Aurora security groups allow all
outbound traffic (`0.0.0.0/0` on all ports).

**What to implement**:

- Restrict ECS task egress to only necessary destinations:
  - HTTPS (443) to ECR, CloudWatch, Secrets Manager endpoints
    (or use VPC endpoints from 3.6)
  - PostgreSQL (5432) to Aurora security group
  - DNS (53) to VPC DNS resolver
  - HTTPS (443) to specific external API endpoints if required
- Restrict Aurora egress to only necessary destinations:
  - HTTPS (443) for CloudWatch log exports
  - Deny all other outbound
- Log blocked egress attempts via VPC Flow Logs (see 2.3)

---

### 4.8 Enable Aurora activity streams

**What to implement**:

- Enable Aurora Database Activity Streams to capture a
  near-real-time stream of database activity
- Send streams to a Kinesis Data Stream
- Integrate with monitoring tools for:
  - Suspicious query detection
  - Unauthorized access attempts
  - Data exfiltration patterns
- Store activity stream data in S3 for long-term audit

**Terraform resources**:

```
aws_rds_cluster_activity_stream
aws_kinesis_stream
```

**References**:
- https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/rds_cluster_activity_stream
- https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/DBActivityStreams.html

---

## CI/CD security pipeline improvements

A summary of recommended changes to the CI/CD pipeline
security tooling.

| Tool | Current state | Action |
| :- | :- | :- |
| Trivy (IaC) | Configured but not in CI | Uncomment pre-commit hook; add GitHub Actions step |
| Trivy (container) | Not configured | Add `trivy image` scan before ECR push |
| SAST | Not configured | Add CodeQL or Semgrep workflow |
| Dependency scanning | Not configured | Enable Dependabot or `trivy fs` |
| License scanning | Configured in `trivy.yaml` | Integrate into CI pipeline |
| Secret scanning | Pre-commit only | Add GitHub secret scanning; add `trufflehog` or `gitleaks` |
| SBOM generation | Not configured | Generate with `trivy` or `syft` on each image build |
| Image signing | Not configured | Add cosign or AWS Signer step |
| Terraform plan review | Manual | Consider `terraform plan` output as PR comment |
| OIDC sub-claim scoping | Broad | Restrict `:sub` to specific branches for apply workflows |

---

## Compliance mapping

How these improvements map to common compliance frameworks:

| Improvement | SOC 2 | CIS AWS | NIST 800-53 | PCI DSS |
| :- | :-: | :-: | :-: | :-: |
| 1.1 CloudTrail | CC6.1, CC7.2 | 3.1-3.11 | AU-2, AU-3 | 10.1-10.3 |
| 1.2 WAF | CC6.1, CC6.6 | - | SC-7 | 6.6 |
| 1.3 Security headers | CC6.1 | - | SC-8 | 6.5 |
| 1.4 Least-privilege IAM | CC6.1, CC6.3 | 1.16 | AC-6 | 7.1-7.2 |
| 1.5 ALB HTTPS | CC6.1, CC6.7 | - | SC-8, SC-23 | 4.1 |
| 2.1 GuardDuty | CC7.2, CC7.3 | - | SI-4 | 11.4 |
| 2.2 AWS Config | CC7.1 | - | CM-3, CM-8 | 1.1 |
| 2.3 VPC Flow Logs | CC7.2 | 3.9 | AU-12 | 10.1 |
| 2.4 ALB access logs | CC7.2 | - | AU-2 | 10.1 |
| 2.5 KMS keys | CC6.1, CC6.7 | 2.8 | SC-12, SC-13 | 3.5-3.6 |
| 2.6 Trivy in CI | CC7.1 | - | SA-11 | 6.3 |
| 3.1 Security Hub | CC7.1, CC7.3 | - | CA-7 | - |
| 3.2 Secrets rotation | CC6.1 | - | IA-5 | 8.2.4 |
| 3.4 ECS hardening | CC6.1 | - | CM-7 | 2.2 |
| 3.6 VPC endpoints | CC6.6 | - | SC-7 | 1.3 |
| 4.3 SAST/dependency scan | CC7.1 | - | SA-11 | 6.3, 6.5 |
| 4.4 Policy as Code | CC6.1 | - | CM-6 | 1.1 |
