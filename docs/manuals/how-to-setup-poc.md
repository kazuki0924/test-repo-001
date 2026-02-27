# How to set up the POC environment

This guide walks through setting up an AWS account from scratch
and deploying the demo applications using the terraform POC module.

- [How to set up the POC environment](#how-to-set-up-the-poc-environment)
  - [Prerequisites](#prerequisites)
  - [AWS account setup](#aws-account-setup)
    - [Create an AWS account](#create-an-aws-account)
    - [Enable IAM Identity Center (SSO)](#enable-iam-identity-center-sso)
    - [Configure AWS CLI with SSO](#configure-aws-cli-with-sso)
    - [Register a domain name](#register-a-domain-name)
  - [Bootstrap the terraform backend](#bootstrap-the-terraform-backend)
    - [Authenticate with AWS](#authenticate-with-aws)
    - [Run the init module](#run-the-init-module)
  - [Deploy the POC infrastructure](#deploy-the-poc-infrastructure)
    - [Architecture overview](#architecture-overview)
    - [Run the POC module](#run-the-poc-module)
    - [Update domain name servers](#update-domain-name-servers)
  - [Build and deploy the demo applications](#build-and-deploy-the-demo-applications)
    - [Deploy the backend API](#deploy-the-backend-api)
    - [Deploy the frontend SPA](#deploy-the-frontend-spa)
  - [Verify the deployment](#verify-the-deployment)
  - [Tear down the environment](#tear-down-the-environment)
  - [Troubleshooting](#troubleshooting)
    - [Certificate validation stuck](#certificate-validation-stuck)
    - [ECS tasks fail to start](#ecs-tasks-fail-to-start)
    - [CloudFront returns 502 errors](#cloudfront-returns-502-errors)
  - [References](#references)

## Prerequisites

Ensure you have the following tools installed and configured
before starting. The devcontainer includes all required tools.

- **AWS CLI v2**: Authenticated with admin permissions
- **terraform**: Version specified in `.env.tool-versions`
- **terragrunt**: Version specified in `.env.tool-versions`
- **Docker**: For building container images
- **gh CLI**: For GitHub authentication (used by terragrunt)
- **A registered domain name**: Required for SSL certificates
  and DNS routing

## AWS account setup

This section covers creating and configuring an AWS account
from scratch.

### Create an AWS account

1. Go to the [AWS sign-up page](https://aws.amazon.com/) and
   select **Create an AWS Account**
1. Enter an email address, account name, and password
1. Provide contact information and select **Business** or
   **Personal** account type
1. Enter payment information (a valid credit card)
1. Complete identity verification via phone or SMS
1. Select the **Basic (Free)** support plan to start

> [!IMPORTANT]
> After account creation, sign in as the root user and enable
> multi-factor authentication (MFA) under
> **Security credentials**. Never use root credentials for
> day-to-day operations.

### Enable IAM Identity Center (SSO)

IAM Identity Center provides centralized access management
for AWS accounts.

1. Sign in to the AWS Management Console as the root user
1. Navigate to **IAM Identity Center** (formerly AWS SSO)
1. Select **Enable** to activate the service
1. Create a permission set with `AdministratorAccess` for
   initial setup
1. Create a user for yourself and assign the permission set
1. Note the SSO start URL (dual-stack) from the **Settings summary** page
   (e.g., `https://ssoins-xxxxx.portal.{region}.app.aws`)

### Configure AWS CLI with SSO

Configure a named profile for SSO authentication:

```bash
aws configure sso
```

Provide the following when prompted:

- **SSO session name**: `project-a`
- **SSO start URL**: Your dual-stack SSO start URL from the previous step
- **SSO Region**: `ap-northeast-1`
- **SSO registration scopes**: `sso:account:access`
- **CLI default client Region**: `ap-northeast-1`
- **CLI default output format**: `json`
- **CLI profile name**: `project-sandbox`

Verify the configuration by logging in:

```bash
aws sso login --profile project-sandbox
```

Set the default profile in your shell environment:

```bash
export AWS_DEFAULT_PROFILE="project-sandbox"
```

### Register a domain name

The POC module requires a domain name for SSL certificates,
CloudFront distribution, and DNS routing.

1. Navigate to **Route 53** in the AWS Console
1. Select **Registered domains** then **Register domains**
1. Search for and register a domain name
1. Wait for the registration to complete (can take up to
   24 hours)

> [!NOTE]
> You can also use a domain from an external registrar.
> In that case, you will need to update the name servers
> at your registrar after terraform creates the Route 53
> hosted zone.

## Bootstrap the terraform backend

The `init` module creates the foundational resources that
terraform needs to manage state.

The resources created by the `init` module include:

| Resource    | Purpose                               |
|-------------|---------------------------------------|
| S3 bucket   | Stores terraform state files          |
| DynamoDB    | Provides state locking                |
| KMS key     | Encrypts state files and secrets      |
| IAM role    | GitHub Actions OIDC authentication    |

### Authenticate with AWS

Log in to your AWS account using SSO:

```bash
aws sso login
```

Authenticate with GitHub (required by terragrunt):

```bash
gh auth login
```

### Run the init module

Navigate to the init module environment directory and run
terragrunt:

```bash
cd infra/terraform/aws/environments/dev/init
```

Check the configuration:

```bash
terragrunt hcl validate --inputs
```

Preview the changes:

```bash
terragrunt plan
```

Apply the changes:

```bash
terragrunt apply
```

> [!WARNING]
> The `init` module creates the S3 bucket and DynamoDB table
> that terraform uses for state management. Run this module
> first before any other modules. The first run uses
> terragrunt's `remote_state` block to bootstrap these
> resources.

## Deploy the POC infrastructure

The POC module deploys a full-stack web application
architecture on AWS.

### Architecture overview

The following diagram shows the resources the POC module
creates:

```text
                    Internet
                       |
                  [CloudFront]
                   /        \
            [S3 Bucket]    [ALB]
            (Frontend)      |
                       [ECS Fargate]
                       (Backend API)
                           |
                     [Private Subnet]
```

The POC module creates these AWS resources:

| Resource              | Description                                  |
|-----------------------|----------------------------------------------|
| VPC                   | Network with public and private subnets      |
| Internet Gateway      | Public internet access for public subnets    |
| NAT Gateway           | Outbound internet for private subnets        |
| S3 bucket             | Hosts the React SPA static assets            |
| ACM certificates      | SSL/TLS for CloudFront and ALB               |
| Security groups       | Network access control for ALB and ECS       |
| ALB                   | Routes API traffic to ECS backend            |
| ECR repository        | Stores backend Docker images                 |
| ECS Fargate cluster   | Runs the backend API container               |
| CloudFront            | CDN for frontend and API routing             |
| Route 53 hosted zone  | DNS management for the domain                |

- **Frontend flow**: Users access the domain, CloudFront
  serves static assets from S3, and client-side routing
  returns `index.html` for all paths
- **Backend flow**: Requests to `/api/*` route through
  CloudFront to the ALB, which forwards them to ECS Fargate
  containers running in private subnets

### Run the POC module

Navigate to the POC module environment directory:

```bash
cd infra/terraform/aws/environments/dev/poc
```

Check, plan, and apply:

```bash
terragrunt hcl validate --inputs
terragrunt plan
terragrunt apply
```

> [!IMPORTANT]
> The `apply` step creates ACM certificates that require DNS
> validation. terraform waits for the validation to complete.
> If you use an external domain registrar, update the name
> servers before running `apply` or the process will time out.

After a successful apply, terraform outputs the following
values:

- `route53_name_servers`: Name servers for the hosted zone
- `cloudfront_distribution_domain_name`: CloudFront URL
- `ecr_repository_url`: ECR repository for backend images
- `ecs_cluster_name`: ECS cluster name
- `ecs_service_name`: ECS service name
- `s3_frontend_bucket`: S3 bucket for frontend assets

### Update domain name servers

After the POC module creates the Route 53 hosted zone,
update your domain's name servers:

1. Copy the `route53_name_servers` from the terraform output
1. Go to your domain registrar (Route 53 Registered domains
   or external registrar)
1. Replace the existing name servers with the values from the
   output
1. Wait for DNS propagation (can take up to 48 hours, but
   often completes sooner)

## Build and deploy the demo applications

The POC includes two demo applications located in the
`services/` directory:

- **example-backend-golang-api**: A Go HTTP server that
  provides a health check endpoint at `GET /api/health`
- **example-frontend-react-spa**: A React + Vite SPA that
  calls the backend health endpoint and displays the result

### Deploy the backend API

Build and push the backend Docker image to ECR:

```bash
# Get the ECR repository URL from terraform output
ECR_URL=$(cd infra/terraform/aws/environments/dev/poc \
  && terragrunt output -raw ecr_repository_url)

# Authenticate Docker with ECR
aws ecr get-login-password --region ap-northeast-1 \
  | docker login --username AWS --password-stdin "$ECR_URL"

# Build the image
docker build \
  -t "$ECR_URL:latest" \
  services/example-backend-golang-api/

# Push to ECR
docker push "$ECR_URL:latest"
```

Force a new deployment of the ECS service to pick up the
new image:

```bash
CLUSTER=$(cd infra/terraform/aws/environments/dev/poc \
  && terragrunt output -raw ecs_cluster_name)
SERVICE=$(cd infra/terraform/aws/environments/dev/poc \
  && terragrunt output -raw ecs_service_name)

aws ecs update-service \
  --cluster "$CLUSTER" \
  --service "$SERVICE" \
  --force-new-deployment
```

### Deploy the frontend SPA

Build the frontend and upload static assets to S3:

```bash
# Install dependencies and build
cd services/example-frontend-react-spa
npm install
npm run build
cd ../..

# Get the S3 bucket name from terraform output
BUCKET=$(cd infra/terraform/aws/environments/dev/poc \
  && terragrunt output -raw s3_frontend_bucket)

# Upload built assets to S3
aws s3 sync \
  services/example-frontend-react-spa/dist/ \
  "s3://$BUCKET/" \
  --delete
```

Invalidate the CloudFront cache to serve the updated content:

```bash
DIST_ID=$(cd infra/terraform/aws/environments/dev/poc \
  && terragrunt output -raw cloudfront_distribution_id)

aws cloudfront create-invalidation \
  --distribution-id "$DIST_ID" \
  --paths "/*"
```

## Verify the deployment

After deploying both applications, verify the setup:

1. Open `https://<your-domain>` in a browser and confirm the
   React SPA loads
1. Confirm the SPA displays the health status from the
   backend API
1. Test the API endpoint with curl:

```bash
curl https://<your-domain>/api/health
# Expected: {"status":"api is healthy"}
```

## Tear down the environment

To remove all POC resources, destroy the modules in reverse
order:

```bash
# Destroy the POC module first
cd infra/terraform/aws/environments/dev/poc
terragrunt destroy

# Destroy the init module (state backend)
cd ../init
terragrunt destroy
```

> [!CAUTION]
> Destroying the `init` module removes the S3 bucket that
> stores terraform state. Do this if you intend to
> remove all infrastructure. In non-prod environments,
> S3 buckets have `force_destroy` turned on, allowing deletion
> even if they contain objects.

## Troubleshooting

### Certificate validation stuck

ACM certificate validation requires DNS records. If
`terragrunt apply` hangs during certificate validation:

1. Check that the Route 53 hosted zone has the CNAME
   validation records
1. Verify that the domain's name servers point to the
   Route 53 hosted zone
1. Confirm DNS propagation with `dig NS <your-domain>`

### ECS tasks fail to start

If the ECS service tasks keep failing:

1. Check CloudWatch logs at
   `/ecs/<prefix><backend-name><suffix>` for container errors
1. Verify the ECR repository has a valid image tagged
   `latest`
1. Confirm the ECS task execution role has permission to pull
   images from ECR
1. Check the security group allows traffic from the ALB on
   port `8080`

### CloudFront returns 502 errors

If CloudFront returns 502 Bad Gateway errors on `/api/*`
routes:

1. Verify the ALB health check passes at `/api/health`
1. Confirm the ECS service has at least one running task
1. Check that the ALB security group allows HTTPS (443)
   inbound traffic
1. Confirm the ACM certificate for the ALB has passed validation

## References

- [AWS account creation](https://aws.amazon.com/premiumsupport/knowledge-center/create-and-activate-aws-account/): AWS documentation on creating an account
- [IAM Identity Center](https://docs.aws.amazon.com/singlesignon/latest/userguide/what-is.html): Setting up SSO for AWS accounts
- [terraform S3 backend](https://developer.hashicorp.com/terraform/language/settings/backends/s3): terraform state management with S3
- [Amazon ECS on Fargate](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/AWS_Fargate.html): Running containers on Fargate
- [CloudFront with S3](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/DownloadDistS3AndCustomOrigins.html): Using S3 as a CloudFront origin
- [ACM DNS validation](https://docs.aws.amazon.com/acm/latest/userguide/dns-validation.html): Validating certificates with DNS records
