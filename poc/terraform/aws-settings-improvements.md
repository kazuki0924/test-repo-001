# AWS Settings Improvements

Future improvements for the AWS infrastructure managed in this project.
Each item is categorized by the AWS Well-Architected Framework pillar it
primarily addresses, tagged with a priority level, and mapped to the
relevant Terraform module or file that would need changes.

- [AWS Settings Improvements](#aws-settings-improvements)
  - [Security](#security)
    - [S1. Web Application Firewall (WAF)](#s1-web-application-firewall-waf)
    - [S2. VPC Flow Logs](#s2-vpc-flow-logs)
    - [S3. CloudTrail](#s3-cloudtrail)
    - [S4. GuardDuty](#s4-guardduty)
    - [S5. Security Hub](#s5-security-hub)
    - [S6. KMS Customer Managed Keys](#s6-kms-customer-managed-keys)
    - [S7. Secrets Manager Rotation](#s7-secrets-manager-rotation)
    - [S8. VPC Endpoints](#s8-vpc-endpoints)
    - [S9. Network ACLs](#s9-network-acls)
    - [S10. Amazon Inspector](#s10-amazon-inspector)
    - [S11. Amazon Macie](#s11-amazon-macie)
    - [S12. IAM Access Analyzer](#s12-iam-access-analyzer)
    - [S13. Security Response Headers](#s13-security-response-headers)
    - [S14. S3 and ALB Access Logs](#s14-s3-and-alb-access-logs)
  - [Reliability](#reliability)
    - [R1. Multi-AZ NAT Gateways](#r1-multi-az-nat-gateways)
    - [R2. Aurora Multi-Instance Default](#r2-aurora-multi-instance-default)
    - [R3. Route 53 Health Checks](#r3-route-53-health-checks)
    - [R4. Cross-Region Disaster Recovery](#r4-cross-region-disaster-recovery)
    - [R5. Aurora Global Database](#r5-aurora-global-database)
    - [R6. AWS Backup](#r6-aws-backup)
    - [R7. S3 Cross-Region Replication](#r7-s3-cross-region-replication)
  - [Performance Efficiency](#performance-efficiency)
    - [P1. ECS Auto Scaling](#p1-ecs-auto-scaling)
    - [P2. Aurora Auto Scaling Read Replicas](#p2-aurora-auto-scaling-read-replicas)
    - [P3. ElastiCache](#p3-elasticache)
    - [P4. CloudFront Cache Optimization](#p4-cloudfront-cache-optimization)
    - [P5. ECS Task Right-Sizing](#p5-ecs-task-right-sizing)
  - [Cost Optimization](#cost-optimization)
    - [C1. Fargate Spot Capacity Provider](#c1-fargate-spot-capacity-provider)
    - [C2. VPC Endpoint for S3 Gateway](#c2-vpc-endpoint-for-s3-gateway)
    - [C3. Aurora Serverless v2](#c3-aurora-serverless-v2)
    - [C4. S3 Intelligent-Tiering](#c4-s3-intelligent-tiering)
    - [C5. Cost Anomaly Detection](#c5-cost-anomaly-detection)
    - [C6. Compute Savings Plans](#c6-compute-savings-plans)
  - [Operational Excellence](#operational-excellence)
    - [O1. CloudWatch Alarms and Dashboards](#o1-cloudwatch-alarms-and-dashboards)
    - [O2. Container Insights](#o2-container-insights)
    - [O3. RDS Performance Insights and Enhanced Monitoring](#o3-rds-performance-insights-and-enhanced-monitoring)
    - [O4. AWS X-Ray Tracing](#o4-aws-x-ray-tracing)
    - [O5. CloudWatch Synthetics](#o5-cloudwatch-synthetics)
    - [O6. Systems Manager Parameter Store](#o6-systems-manager-parameter-store)
    - [O7. AWS Config Rules](#o7-aws-config-rules)
    - [O8. Centralized Logging with S3 Export](#o8-centralized-logging-with-s3-export)
    - [O9. SNS Notification Topics](#o9-sns-notification-topics)
  - [Sustainability](#sustainability)
    - [U1. Graviton-Based Fargate Tasks](#u1-graviton-based-fargate-tasks)
    - [U2. Aurora I/O-Optimized Storage](#u2-aurora-io-optimized-storage)

---

## Security

### S1. Web Application Firewall (WAF)

| | |
| :-- | :-- |
| Priority | **Critical** |
| Status | Placeholder exists in `infra/terraform/aws/modules/tbd/02_waf.tf` |
| Affected modules | `poc-frontend` (CloudFront), `poc-backend` (ALB), `infra/modules/poc` |

**Current state**: CloudFront and ALB accept all traffic without
filtering. No rate limiting, no managed rule groups, no geographic
blocking.

**Improvement**: Attach an AWS WAF v2 Web ACL to both the CloudFront
distribution and the ALB. Enable the following managed rule groups at
minimum:

- `AWSManagedRulesCommonRuleSet` (OWASP top 10)
- `AWSManagedRulesSQLiRuleSet` (SQL injection)
- `AWSManagedRulesKnownBadInputsRuleSet` (known bad inputs)
- Rate-based rule (e.g. 2000 requests per 5 minutes per IP)

**Terraform resources**:
- `aws_wafv2_web_acl`
- `aws_wafv2_web_acl_association` (ALB)
- `web_acl_id` argument on `aws_cloudfront_distribution`

> [!NOTE]
> CloudFront WAF resources must be created in `us-east-1`. Use the
> secondary provider (`provider = aws.secondary`) for this.

---

### S2. VPC Flow Logs

| | |
| :-- | :-- |
| Priority | **Critical** |
| Status | TODO comment in `infra/modules/poc/01_network.tf` |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: No network traffic logging. Cannot detect anomalous
traffic patterns or perform forensic analysis.

**Improvement**: Enable VPC Flow Logs to CloudWatch Logs or S3. Log
both accepted and rejected traffic.

**Terraform resources**:
- `aws_flow_log`
- `aws_cloudwatch_log_group` (destination)
- `aws_iam_role` + `aws_iam_role_policy` (publish permissions)

---

### S3. CloudTrail

| | |
| :-- | :-- |
| Priority | **Critical** |
| Status | Placeholder exists in `infra/terraform/aws/modules/tbd/01_cloudtrail.tf` |
| Affected modules | Organization-level, `infra/modules/init` |

**Current state**: No API activity audit trail. Cannot track who made
what changes or when.

**Improvement**: Enable an organization-wide CloudTrail trail with:

- Management events (all regions)
- Data events for S3 and Lambda (optional, higher cost)
- Log file validation enabled
- Encryption with KMS customer managed key
- Delivery to a dedicated S3 bucket with lifecycle policies

**Terraform resources**:
- `aws_cloudtrail`
- `aws_s3_bucket` (log destination)
- `aws_kms_key` (encryption)

---

### S4. GuardDuty

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Placeholder exists in `infra/terraform/aws/modules/tbd/03_guardduty.tf` |
| Affected modules | Organization-level |

**Current state**: No automated threat detection. Malicious activity
such as compromised credentials or unusual API calls goes undetected.

**Improvement**: Enable GuardDuty across all accounts in the
organization with a delegated administrator. Enable these protection
plans:

- S3 Protection
- ECS Runtime Monitoring
- RDS Login Activity Monitoring
- Lambda Network Activity Monitoring (if Lambda is adopted)

**Terraform resources**:
- `aws_guardduty_detector`
- `aws_guardduty_organization_configuration`
- `aws_guardduty_member`

---

### S5. Security Hub

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Not started |
| Affected modules | Organization-level |

**Current state**: No centralized view of security posture. Findings
from GuardDuty, Inspector, Macie, and Config are not aggregated.

**Improvement**: Enable Security Hub with the AWS Foundational Security
Best Practices standard and CIS AWS Foundations Benchmark. Aggregate
findings across all member accounts.

**Terraform resources**:
- `aws_securityhub_account`
- `aws_securityhub_organization_configuration`
- `aws_securityhub_standards_subscription`

---

### S6. KMS Customer Managed Keys

| | |
| :-- | :-- |
| Priority | **High** |
| Status | SOPS KMS key exists in `infra/modules/init`; other services use AWS-managed keys |
| Affected modules | `poc-frontend`, `poc-backend`, `poc-db`, `infra/modules/poc` |

**Current state**: S3 uses `AES256` (SSE-S3). Aurora uses the default
RDS encryption key. ECR uses `AES256`. No customer control over key
rotation or access policies.

**Improvement**: Create dedicated KMS keys for:

| Service | Key alias | Purpose |
| :-- | :-- | :-- |
| S3 | `alias/<prefix>kms-s3` | Bucket encryption |
| Aurora | `alias/<prefix>kms-rds` | Cluster storage encryption |
| ECR | `alias/<prefix>kms-ecr` | Image encryption |
| CloudWatch Logs | `alias/<prefix>kms-logs` | Log group encryption |
| Secrets Manager | `alias/<prefix>kms-secrets` | Secret encryption |

Enable automatic annual key rotation. Restrict key usage via key
policies.

**Terraform resources**:
- `aws_kms_key` + `aws_kms_alias` per service
- Update `kms_key_id` on existing resources

---

### S7. Secrets Manager Rotation

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Aurora uses `manage_master_user_password = true` but no rotation policy |
| Affected modules | `poc-db`, `infra/modules/poc` |

**Current state**: Aurora master password is managed by Secrets Manager
but has no automatic rotation schedule. Application secrets (API keys,
tokens) are not stored in Secrets Manager.

**Improvement**:

- Configure automatic rotation for the Aurora master password
  (30-day or 90-day schedule)
- Store application secrets in Secrets Manager with rotation
  Lambda functions
- Audit secret access via CloudTrail

**Terraform resources**:
- `aws_secretsmanager_secret_rotation`
- `aws_lambda_function` (rotation function)
- `aws_secretsmanager_secret` (application secrets)

---

### S8. VPC Endpoints

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Not started |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: All AWS API calls from private subnets traverse
the NAT Gateway and public internet. This exposes traffic and increases
data transfer costs.

**Improvement**: Add VPC endpoints for frequently used services:

| Type | Service | Benefit |
| :-- | :-- | :-- |
| Gateway | S3 | Free, reduces NAT costs |
| Gateway | DynamoDB | Free, reduces NAT costs |
| Interface | ECR API | Keeps image pulls private |
| Interface | ECR Docker | Keeps image pulls private |
| Interface | CloudWatch Logs | Keeps log delivery private |
| Interface | Secrets Manager | Keeps secret access private |
| Interface | STS | Keeps IAM auth private |

**Terraform resources**:
- `aws_vpc_endpoint` (gateway and interface types)
- `aws_vpc_endpoint_route_table_association` (gateway endpoints)
- `aws_security_group` (interface endpoints)

---

### S9. Network ACLs

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Using default NACLs (allow all) |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: Default NACLs permit all inbound and outbound
traffic. Security groups are the only network filtering layer.

**Improvement**: Add custom NACLs as a defense-in-depth measure:

- Public subnets: allow HTTP/HTTPS inbound, ephemeral ports outbound
- Private subnets: allow traffic from public subnets on application
  ports, deny direct internet inbound
- Database subnets (if separated): allow PostgreSQL (5432) only from
  private subnets

**Terraform resources**:
- `aws_network_acl`
- `aws_network_acl_rule`
- `aws_network_acl_association`

---

### S10. Amazon Inspector

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Not started |
| Affected modules | Organization-level |

**Current state**: ECR image scanning on push is enabled but limited
to basic vulnerability detection. No runtime vulnerability scanning of
running containers or EC2 instances.

**Improvement**: Enable Amazon Inspector v2 for:

- ECR container image scanning (enhanced, beyond basic)
- Lambda function code scanning (if Lambda is adopted)
- Continuous vulnerability assessment

**Terraform resources**:
- `aws_inspector2_enabler`
- `aws_inspector2_organization_configuration`

---

### S11. Amazon Macie

| | |
| :-- | :-- |
| Priority | **Low** |
| Status | Not started |
| Affected modules | Organization-level |

**Current state**: No sensitive data discovery or classification.
If PII or credentials are accidentally stored in S3, there is no
detection mechanism.

**Improvement**: Enable Macie for S3 buckets to automatically
discover and classify sensitive data (PII, financial data,
credentials). Schedule automated discovery jobs.

**Terraform resources**:
- `aws_macie2_account`
- `aws_macie2_classification_job`

---

### S12. IAM Access Analyzer

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Not started |
| Affected modules | Organization-level, `infra/modules/init` |

**Current state**: No automated analysis of IAM policies or resource
policies for unintended external access. The GitHub Actions IAM role
uses `PowerUserAccess` + `IAMFullAccess`, which is overly broad.

**Improvement**:

- Enable IAM Access Analyzer at the organization level to detect
  resources shared externally
- Use Access Analyzer policy generation to create least-privilege
  policies for the GitHub Actions role based on actual usage
- Replace `PowerUserAccess` with a scoped-down custom policy

**Terraform resources**:
- `aws_accessanalyzer_analyzer`

---

### S13. Security Response Headers

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Not started |
| Affected modules | `poc-frontend`, `infra/modules/poc` |

**Current state**: CloudFront does not inject security headers.
Browsers receive no `Content-Security-Policy`, `Strict-Transport-Security`,
or `X-Content-Type-Options` headers.

**Improvement**: Add a CloudFront response headers policy with:

- `Strict-Transport-Security: max-age=63072000; includeSubDomains; preload`
- `Content-Security-Policy: default-src 'self'; ...`
- `X-Content-Type-Options: nosniff`
- `X-Frame-Options: DENY`
- `Referrer-Policy: strict-origin-when-cross-origin`

**Terraform resources**:
- `aws_cloudfront_response_headers_policy`
- Update `response_headers_policy_id` on the distribution

---

### S14. S3 and ALB Access Logs

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Not configured in POC modules |
| Affected modules | `poc-frontend`, `poc-backend`, `infra/modules/poc` |

**Current state**: S3 bucket access logs and ALB access logs are not
enabled. No visibility into who accesses stored objects or which
requests hit the load balancer.

**Improvement**:

- Enable S3 server access logging to a dedicated logging bucket
- Enable ALB access logs to S3 (requires an S3 bucket with the
  ELB service principal policy)
- Apply lifecycle policies to rotate logs (e.g. 90 days to
  Standard-IA, 365 days to Glacier, delete after 730 days)

**Terraform resources**:
- `aws_s3_bucket_logging`
- `aws_lb` `access_logs` block
- `aws_s3_bucket_lifecycle_configuration`

---

## Reliability

### R1. Multi-AZ NAT Gateways

| | |
| :-- | :-- |
| Priority | **Critical** |
| Status | Single NAT Gateway in first public subnet |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: A single NAT Gateway in one AZ handles all
outbound traffic from private subnets. If that AZ fails, ECS tasks
cannot pull images, reach AWS APIs, or connect to external services.

**Improvement**: Deploy one NAT Gateway per AZ. Update route tables
so each private subnet routes through the NAT Gateway in its own AZ.

**Terraform changes**:
- Create `aws_nat_gateway` per AZ (use `for_each` over AZs)
- Create `aws_route_table` per private subnet
- Update `aws_route` to point to the local AZ NAT Gateway

> [!NOTE]
> Each NAT Gateway costs ~$32/month + data processing. For non-prod
> environments, consider keeping a single NAT Gateway to reduce costs
> and only deploying multi-AZ for production.

---

### R2. Aurora Multi-Instance Default

| | |
| :-- | :-- |
| Priority | **Critical** |
| Status | Default `db_instance_count = 1` |
| Affected modules | `poc-db`, `infra/modules/poc` |

**Current state**: Aurora cluster runs a single instance by default.
No automatic failover target exists if the writer instance fails.

**Improvement**: Set the default `db_instance_count` to 2 for
production environments. The reader instance serves as an automatic
failover target and can handle read traffic.

**Terraform changes**:
- Use environment-aware defaults:
  - `non-prod`: 1 instance (cost savings)
  - `prod`: 2 instances minimum (HA)
- Add `promotion_tier` differentiation for failover priority

---

### R3. Route 53 Health Checks

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Not started |
| Affected modules | `poc-frontend`, `infra/modules/poc` |

**Current state**: Route 53 DNS records are simple aliases. No health
checks verify that the origin (CloudFront, ALB) is healthy. Failover
routing is not possible.

**Improvement**: Create Route 53 health checks for:

- CloudFront distribution endpoint (HTTPS, check `/`)
- ALB endpoint (HTTPS, check `/health`)
- Integrate with CloudWatch alarms for composite health checks

**Terraform resources**:
- `aws_route53_health_check`
- `aws_cloudwatch_metric_alarm` (health check metric)

---

### R4. Cross-Region Disaster Recovery

| | |
| :-- | :-- |
| Priority | **Low** |
| Status | Not started |
| Affected modules | All |

**Current state**: All resources are in a single region
(`ap-northeast-1`). A regional outage takes down the entire platform.

**Improvement** (long-term): Implement a pilot-light or warm-standby
DR strategy in the secondary region (`us-east-1`):

- S3 cross-region replication for static assets
- Aurora Global Database for database replication
- ECR cross-region replication for container images
- Route 53 failover routing policy
- Pre-provisioned VPC and networking in the DR region

---

### R5. Aurora Global Database

| | |
| :-- | :-- |
| Priority | **Low** |
| Status | Not started |
| Affected modules | `poc-db`, `infra/modules/poc` |

**Current state**: Aurora cluster is single-region. RPO is limited by
backup frequency. Cross-region failover requires manual intervention
and significant downtime.

**Improvement**: Convert to Aurora Global Database for:

- Sub-second cross-region replication (RPO < 1 second)
- Managed cross-region failover (RTO < 1 minute)
- Low-latency reads in the secondary region

**Terraform resources**:
- `aws_rds_global_cluster`
- Secondary `aws_rds_cluster` in DR region

---

### R6. AWS Backup

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Not started |
| Affected modules | Organization-level, `poc-db` |

**Current state**: Aurora has built-in automated backups, but there is
no centralized backup management, no cross-account backup vault, and
no backup compliance reporting.

**Improvement**: Use AWS Backup to:

- Centralize backup policies across services (Aurora, EBS, S3)
- Create backup vaults with KMS encryption
- Define backup plans (daily with 35-day retention, monthly with
  1-year retention)
- Copy backups to a separate account or region
- Enable backup compliance reporting via AWS Backup Audit Manager

**Terraform resources**:
- `aws_backup_vault`
- `aws_backup_plan`
- `aws_backup_selection`
- `aws_backup_vault_policy`

---

### R7. S3 Cross-Region Replication

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Not started |
| Affected modules | `poc-frontend`, `infra/modules/init` |

**Current state**: S3 buckets (frontend assets, Terraform state) exist
in a single region with no replication.

**Improvement**: Enable cross-region replication for:

- Terraform state bucket (protect against state loss)
- Frontend asset bucket (enable fast DR failover)

**Terraform resources**:
- `aws_s3_bucket_replication_configuration`
- `aws_iam_role` (replication role)
- Destination `aws_s3_bucket` in secondary region

---

## Performance Efficiency

### P1. ECS Auto Scaling

| | |
| :-- | :-- |
| Priority | **Critical** |
| Status | Commented out in `poc-backend` and `infra/modules/poc` |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: `desired_count` is static (default 1). The service
cannot scale in response to load. Traffic spikes cause degraded
performance or outages.

**Improvement**: Enable Application Auto Scaling with target-tracking
policies:

| Metric | Target | Scale range |
| :-- | :-- | :-- |
| CPU utilization | 70% | 1-10 tasks (non-prod), 2-50 tasks (prod) |
| Memory utilization | 80% | Same |
| ALB request count per target | 1000 | Same |

Add scale-in cooldown (300s) and scale-out cooldown (60s) to prevent
flapping.

**Terraform resources**:
- `aws_appautoscaling_target`
- `aws_appautoscaling_policy` (target tracking)

---

### P2. Aurora Auto Scaling Read Replicas

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Not started |
| Affected modules | `poc-db`, `infra/modules/poc` |

**Current state**: Reader instance count is static. Read-heavy
workloads cannot automatically scale.

**Improvement**: Add Aurora Auto Scaling for read replicas:

- Target CPU utilization: 70%
- Min capacity: 1 reader
- Max capacity: 5 readers (production)
- Cooldown: 300s scale-in, 60s scale-out

**Terraform resources**:
- `aws_appautoscaling_target` (RDS cluster)
- `aws_appautoscaling_policy`

---

### P3. ElastiCache

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Not started |
| Affected modules | New module required |

**Current state**: No caching layer. Every read hits Aurora directly.
High-frequency queries add unnecessary database load.

**Improvement**: Add an ElastiCache Redis cluster (or Valkey) in
private subnets for:

- Session storage
- API response caching
- Database query result caching
- Rate limiting counters

**Terraform resources**:
- `aws_elasticache_replication_group`
- `aws_elasticache_subnet_group`
- `aws_security_group` (allow from ECS SG on port 6379)

---

### P4. CloudFront Cache Optimization

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Basic caching configured |
| Affected modules | `poc-frontend`, `infra/modules/poc` |

**Current state**: CloudFront uses default cache behavior. No cache
key policy optimization. No origin request policy to minimize origin
requests.

**Improvement**:

- Create a managed cache policy for static assets with long TTL
  (e.g. 1 year for hashed filenames like `main.abc123.js`)
- Create a separate cache policy for `index.html` with short TTL
  (e.g. 5 minutes) to enable quick deployments
- Add an origin request policy to forward only necessary headers
- Enable Origin Shield for an additional caching layer in
  high-traffic regions

**Terraform resources**:
- `aws_cloudfront_cache_policy`
- `aws_cloudfront_origin_request_policy`
- `origin_shield` block on `aws_cloudfront_distribution`

---

### P5. ECS Task Right-Sizing

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Defaults at minimum Fargate size (256 CPU, 512 MB) |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: Default task size is the smallest Fargate
configuration. Production workloads likely need more resources.

**Improvement**:

- Establish baseline performance metrics with Container Insights
- Use environment-aware defaults:
  - `non-prod`: 256 CPU / 512 MB (cost savings)
  - `prod`: 512-1024 CPU / 1024-2048 MB (based on profiling)
- Monitor and adjust based on actual CPU/memory utilization
- Consider ARM64 (Graviton) for 20% better price-performance

---

## Cost Optimization

### C1. Fargate Spot Capacity Provider

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Capacity provider strategy commented out |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: All ECS tasks use on-demand Fargate pricing.

**Improvement**: Enable a mixed capacity provider strategy:

- `FARGATE`: base 1 (always-on minimum), weight 1
- `FARGATE_SPOT`: base 0, weight 3

This routes ~75% of scaling tasks to Spot (up to 70% discount) while
keeping a baseline on on-demand for reliability. Only suitable for
stateless, interruption-tolerant workloads.

**Terraform resources**:
- `aws_ecs_cluster_capacity_providers`
- `capacity_provider_strategy` on `aws_ecs_service`

> [!NOTE]
> For non-prod environments only. Production should evaluate Spot
> interruption impact before enabling.

---

### C2. VPC Endpoint for S3 Gateway

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Not started |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: S3 traffic from ECS tasks traverses the NAT
Gateway, incurring data processing charges ($0.045/GB).

**Improvement**: Add an S3 Gateway VPC endpoint (free). All S3 traffic
routes through the endpoint instead of the NAT Gateway, eliminating
data processing charges.

**Terraform resources**:
- `aws_vpc_endpoint` (type `Gateway`, service `com.amazonaws.<region>.s3`)
- `aws_vpc_endpoint_route_table_association`

---

### C3. Aurora Serverless v2

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Using provisioned Aurora instances |
| Affected modules | `poc-db`, `infra/modules/poc` |

**Current state**: Aurora uses provisioned instances (`db.t4g.medium`)
that run 24/7 regardless of load.

**Improvement**: Evaluate Aurora Serverless v2 for non-prod
environments:

- Scales from 0.5 to 128 ACUs based on demand
- Pay only for capacity consumed
- Ideal for dev/staging with intermittent usage patterns
- Mix provisioned writer + Serverless v2 reader for production

**Terraform changes**:
- Add `serverlessv2_scaling_configuration` to `aws_rds_cluster`
- Use `db.serverless` instance class for reader instances

---

### C4. S3 Intelligent-Tiering

| | |
| :-- | :-- |
| Priority | **Low** |
| Status | Not started |
| Affected modules | `poc-frontend`, `infra/modules/init` |

**Current state**: All S3 objects use the Standard storage class.
Infrequently accessed objects (old build artifacts, old logs) incur
full storage costs.

**Improvement**: Add lifecycle rules:

| Transition | Days | Storage class |
| :-- | :-- | :-- |
| Current → Standard-IA | 30 | Infrequent Access |
| Standard-IA → Glacier IR | 90 | Glacier Instant Retrieval |
| Glacier IR → Glacier DA | 180 | Glacier Deep Archive |
| Delete | 730 | N/A |

For the Terraform state bucket, use S3 Intelligent-Tiering (automatic
tier management with no retrieval fees).

**Terraform resources**:
- `aws_s3_bucket_lifecycle_configuration`
- `aws_s3_bucket_intelligent_tiering_configuration`

---

### C5. Cost Anomaly Detection

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Not started |
| Affected modules | Organization-level |

**Current state**: No automated cost monitoring. Unexpected charges
(e.g. from misconfigured resources or a security breach) go unnoticed
until the monthly bill.

**Improvement**: Enable AWS Cost Anomaly Detection with:

- Service-level monitors (ECS, RDS, S3, CloudFront, NAT Gateway)
- Alert threshold: 20% above expected spend
- SNS notification to the platform team

**Terraform resources**:
- `aws_ce_anomaly_monitor`
- `aws_ce_anomaly_subscription`

---

### C6. Compute Savings Plans

| | |
| :-- | :-- |
| Priority | **Low** |
| Status | Not started |
| Affected modules | Organization-level |

**Current state**: All Fargate and Aurora compute uses on-demand
pricing.

**Improvement**: Once baseline usage is established (3+ months of
production data), purchase Compute Savings Plans:

- 1-year no-upfront commitment for predictable savings (~20%)
- Covers Fargate, Lambda, and EC2 (if used)
- Use AWS Cost Explorer recommendations to determine commitment
  amount

> [!NOTE]
> Savings Plans should be purchased manually or via a separate
> process, not managed in Terraform (they cannot be destroyed).

---

## Operational Excellence

### O1. CloudWatch Alarms and Dashboards

| | |
| :-- | :-- |
| Priority | **Critical** |
| Status | Not started |
| Affected modules | All POC modules |

**Current state**: No CloudWatch alarms. No dashboards. Issues are
only discovered when users report them.

**Improvement**: Create alarms for critical metrics:

| Service | Metric | Threshold | Action |
| :-- | :-- | :-- | :-- |
| ECS | CPUUtilization | > 85% for 5 min | SNS alert |
| ECS | MemoryUtilization | > 90% for 5 min | SNS alert |
| ECS | RunningTaskCount | < desired_count for 5 min | SNS alert |
| ALB | HTTPCode_Target_5XX_Count | > 10 per 5 min | SNS alert |
| ALB | TargetResponseTime | > 2s p99 for 5 min | SNS alert |
| ALB | UnHealthyHostCount | > 0 for 5 min | SNS alert |
| Aurora | CPUUtilization | > 80% for 10 min | SNS alert |
| Aurora | FreeableMemory | < 256 MB for 10 min | SNS alert |
| Aurora | DatabaseConnections | > 80% max for 5 min | SNS alert |
| CloudFront | 5xxErrorRate | > 1% for 5 min | SNS alert |
| NAT Gateway | ErrorPortAllocation | > 0 for 5 min | SNS alert |

Create a CloudWatch dashboard aggregating these metrics for at-a-glance
monitoring.

**Terraform resources**:
- `aws_cloudwatch_metric_alarm`
- `aws_cloudwatch_dashboard`
- `aws_sns_topic` + `aws_sns_topic_subscription`

---

### O2. Container Insights

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Disabled by default (`container_insights = false`) |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: ECS cluster has Container Insights disabled. No
visibility into container-level CPU, memory, network, and disk metrics.

**Improvement**: Enable Container Insights by setting
`containerInsights = "enabled"` on the ECS cluster. This provides:

- Task-level and service-level metrics
- Performance log events in CloudWatch Logs
- Pre-built CloudWatch dashboards
- Integration with CloudWatch alarms

**Terraform changes**:
- Set `container_insights` variable default to `true` for production
- Update `aws_ecs_cluster` setting value

> [!NOTE]
> Container Insights adds ~$0.01/task/hour in CloudWatch costs.
> Consider enabling only for production.

---

### O3. RDS Performance Insights and Enhanced Monitoring

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Not started |
| Affected modules | `poc-db`, `infra/modules/poc` |

**Current state**: No database performance visibility beyond basic
CloudWatch metrics. Cannot identify slow queries, lock contention, or
wait events.

**Improvement**:

- **Performance Insights**: Enable on Aurora instances to visualize
  database load, identify top SQL queries, and analyze wait events.
  Free tier includes 7 days of retention.
- **Enhanced Monitoring**: Enable at 15-second granularity for
  OS-level metrics (CPU, memory, I/O, processes). Requires an IAM
  role.

**Terraform changes**:
- `performance_insights_enabled = true` on `aws_rds_cluster_instance`
- `performance_insights_retention_period = 7` (free tier)
- `monitoring_interval = 15` on `aws_rds_cluster_instance`
- `monitoring_role_arn` IAM role for Enhanced Monitoring

---

### O4. AWS X-Ray Tracing

| | |
| :-- | :-- |
| Priority | **Low** |
| Status | Not started |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: No distributed tracing. Cannot trace requests
end-to-end from CloudFront through ALB to ECS to Aurora.

**Improvement**: Enable X-Ray tracing:

- Instrument the application container with the X-Ray SDK or
  OpenTelemetry collector sidecar
- Enable X-Ray tracing on the ALB
- Create a service map for visualizing request flows
- Set sampling rules to control costs

**Terraform resources**:
- `aws_xray_sampling_rule`
- Sidecar container definition in ECS task definition
- IAM permissions for `xray:PutTraceSegments`

---

### O5. CloudWatch Synthetics

| | |
| :-- | :-- |
| Priority | **Low** |
| Status | Not started |
| Affected modules | New module required |

**Current state**: No synthetic monitoring. Availability and
performance are only measured from real user traffic.

**Improvement**: Create CloudWatch Synthetics canaries to:

- Monitor frontend availability (load `index.html`, verify render)
- Monitor API health (call `/health` endpoint)
- Monitor critical user flows (login, key transactions)
- Run from multiple regions on a schedule (every 5 minutes)

**Terraform resources**:
- `aws_synthetics_canary`
- `aws_s3_bucket` (canary artifacts)
- `aws_iam_role` (canary execution role)

---

### O6. Systems Manager Parameter Store

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Not started |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: Application configuration is passed via ECS task
definition environment variables or hardcoded. No centralized
configuration management.

**Improvement**: Use SSM Parameter Store for:

- Non-sensitive configuration (`/app/<env>/database_host`, etc.)
- Use `SecureString` parameters encrypted with KMS for sensitive
  values
- Reference parameters in ECS task definitions via `valueFrom`
- Enable parameter change notifications via EventBridge

**Terraform resources**:
- `aws_ssm_parameter`
- Update ECS task definition `secrets` block

---

### O7. AWS Config Rules

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Placeholder exists in `infra/terraform/aws/modules/tbd/04_config.tf` |
| Affected modules | Organization-level |

**Current state**: No compliance monitoring. Configuration drift and
non-compliant resources are not detected.

**Improvement**: Enable AWS Config with managed rules:

| Rule | Purpose |
| :-- | :-- |
| `s3-bucket-server-side-encryption-enabled` | Verify S3 encryption |
| `s3-bucket-public-read-prohibited` | Block public S3 access |
| `rds-storage-encrypted` | Verify RDS encryption |
| `vpc-flow-logs-enabled` | Verify flow logs |
| `cloudtrail-enabled` | Verify CloudTrail |
| `iam-root-access-key-check` | No root access keys |
| `restricted-ssh` | No public SSH access |

**Terraform resources**:
- `aws_config_configuration_recorder`
- `aws_config_delivery_channel`
- `aws_config_config_rule`

---

### O8. Centralized Logging with S3 Export

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | CloudWatch Logs only, short retention |
| Affected modules | All POC modules |

**Current state**: Logs are stored in CloudWatch Logs with 7-30 day
retention. No long-term archival or cross-account aggregation.

**Improvement**:

- Create a dedicated logging S3 bucket with lifecycle policies
- Set up CloudWatch Logs subscription filters to export logs to S3
  via Kinesis Data Firehose
- Retain CloudWatch Logs for 30 days (operational use)
- Retain S3 logs for 1+ year (compliance, forensics)
- Consider OpenSearch Service for log analytics if query volume
  justifies the cost

**Terraform resources**:
- `aws_kinesis_firehose_delivery_stream`
- `aws_cloudwatch_log_subscription_filter`
- `aws_s3_bucket` (log archive)

---

### O9. SNS Notification Topics

| | |
| :-- | :-- |
| Priority | **High** |
| Status | Not started |
| Affected modules | New resources in all environments |

**Current state**: No notification infrastructure. Alarms, security
findings, and operational events have no delivery channel.

**Improvement**: Create SNS topics for different notification
categories:

| Topic | Subscribers | Sources |
| :-- | :-- | :-- |
| `<prefix>sns-critical` | PagerDuty / on-call | ECS failures, DB down |
| `<prefix>sns-warning` | Slack / email | High CPU, scaling events |
| `<prefix>sns-security` | Security team | GuardDuty, WAF blocks |
| `<prefix>sns-cost` | Finance / platform | Cost anomalies |

**Terraform resources**:
- `aws_sns_topic`
- `aws_sns_topic_subscription`
- `aws_sns_topic_policy`

---

## Sustainability

### U1. Graviton-Based Fargate Tasks

| | |
| :-- | :-- |
| Priority | **Medium** |
| Status | Not started |
| Affected modules | `poc-backend`, `infra/modules/poc` |

**Current state**: ECS tasks use the default x86_64 architecture.

**Improvement**: Switch to ARM64 (Graviton) runtime platform:

- Up to 20% better price-performance than x86
- Up to 60% less energy consumption
- Requires ARM64 container images (multi-arch build in CI)

**Terraform changes**:
- Set `runtime_platform` on `aws_ecs_task_definition`:
  ```
  cpu_architecture        = "ARM64"
  operating_system_family = "LINUX"
  ```
- Update ECR image build pipeline for multi-arch

---

### U2. Aurora I/O-Optimized Storage

| | |
| :-- | :-- |
| Priority | **Low** |
| Status | Not started |
| Affected modules | `poc-db`, `infra/modules/poc` |

**Current state**: Aurora uses Standard storage with per-I/O charges.

**Improvement**: Evaluate Aurora I/O-Optimized storage type for
workloads where I/O costs exceed 25% of total Aurora spend:

- Eliminates per-I/O charges
- Predictable pricing
- Up to 40% cost savings for I/O-intensive workloads

**Terraform changes**:
- Set `storage_type = "aurora-iopt1"` on `aws_rds_cluster`
