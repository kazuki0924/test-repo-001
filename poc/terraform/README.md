# terraform POC

Simplified terraform setup for hosting a React single-page
application (SPA) and a Go backend API on AWS.

- [terraform POC](#terraform-poc)
  - [Overview](#overview)
  - [Architecture](#architecture)
  - [Directory structure](#directory-structure)
  - [Prerequisites](#prerequisites)
  - [Setup from scratch](#setup-from-scratch)
  - [Usage](#usage)
    - [Configure variables](#configure-variables)
    - [Deploy the infrastructure](#deploy-the-infrastructure)
    - [Deploy everything](#deploy-everything)
    - [Build and deploy the frontend](#build-and-deploy-the-frontend)
    - [Invalidate the CloudFront cache](#invalidate-the-cloudfront-cache)
    - [Build and deploy the backend](#build-and-deploy-the-backend)
    - [Send an email via SES](#send-an-email-via-ses)
    - [Send an SMS via SNS](#send-an-sms-via-sns)
  - [Tear down](#tear-down)
  - [Troubleshooting](#troubleshooting)
    - [Certificate validation hangs](#certificate-validation-hangs)
    - [CloudFront returns 403 errors](#cloudfront-returns-403-errors)
    - [ECS tasks fail with CannotPullContainerError](#ecs-tasks-fail-with-cannotpullcontainererror)
    - [ECS tasks keep restarting](#ecs-tasks-keep-restarting)

## Overview

This setup provisions the AWS resources required to serve
a React SPA behind a custom domain with HTTPS and run a Go
backend API on ECS Fargate behind an Application Load
Balancer.

| Resource              | Purpose                                  |
|-----------------------|------------------------------------------|
| S3 bucket             | Hosts the React build artifacts          |
| CloudFront            | CDN with HTTPS and SPA routing           |
| ACM certificate       | SSL/TLS certificate with DNS validation  |
| Route 53 records      | Points the custom domain to CloudFront   |
| Origin access control | Restricts S3 access to CloudFront        |
| VPC                   | Network isolation for backend services   |
| ECR                   | Docker image registry for the backend    |
| ALB                   | Load balancer for ECS tasks              |
| ECS (Fargate)         | Runs the backend API containers          |
| Aurora PostgreSQL     | Managed database for the backend         |
| SES                   | Sends emails from a verified domain      |
| SNS                   | Sends SMS messages to phone numbers      |

## Architecture

### Frontend

Traffic flows from users to the S3 bucket through
CloudFront:

```text
    User
     |
     | HTTPS
     v
 [Route 53]
     |
     v
 [CloudFront] -- TLS via ACM certificate
     |
     | OAC (origin access control)
     v
 [S3 Bucket]
 (React build)
```

- **HTTPS enforcement**: CloudFront redirects HTTP to HTTPS
- **SPA routing**: CloudFront returns `index.html` for 403
  and 404 errors so client-side routing works
- **Private bucket**: S3 blocks all public access;
  CloudFront reads objects through the origin access control

### Backend

Traffic flows from users through the ALB to ECS Fargate
tasks running in private subnets:

```text
    User
     |
     | HTTP/HTTPS
     v
 [ALB] (public subnets)
     |
     v
 [ECS Fargate] (private subnets)
     |
     v
 [Aurora PostgreSQL] (private subnets)
```

- **Private networking**: ECS tasks and the database run in
  private subnets; only the ALB is publicly accessible
- **NAT gateways**: Provide outbound internet access for ECS
  tasks (pulling images, external API calls)
- **Health checks**: ALB monitors `/api/health` on the
  backend containers

## Directory structure

```text
poc/terraform/aws/
├── environments/
│   └── dev/
│       ├── main.tf                  # Calls the poc modules
│       ├── providers.tf             # AWS provider and backend
│       ├── variables.tf             # Input variables
│       ├── outputs.tf               # Output values
│       └── .auto.tfvars             # Variable values
└── modules/
    ├── poc-frontend/
    │   ├── main.tf                  # S3, CloudFront, ACM, Route 53
    │   ├── variables.tf             # Module input variables
    │   ├── outputs.tf               # Module outputs
    │   └── versions.tf              # Provider requirements
    ├── poc-backend/
    │   ├── main.tf                  # VPC, ECR, ALB, ECS (Fargate)
    │   ├── variables.tf             # Module input variables
    │   └── outputs.tf               # Module outputs
    └── poc-db/
        ├── main.tf                  # Aurora PostgreSQL cluster
        ├── variables.tf             # Module input variables
        └── outputs.tf               # Module outputs

services/
├── example-frontend-react-spa/      # React SPA (Vite + TypeScript)
│   ├── package.json
│   ├── pnpm-lock.yaml
│   ├── src/
│   └── ...
└── example-backend-golang-api/      # Go API server
    ├── Dockerfile
    ├── go.mod
    ├── main.go
    ├── cmd/
    │   ├── send-email/main.go       # CLI to send email via SES
    │   └── send-sms/main.go         # CLI to send SMS via SNS
    └── notification/
        ├── email.go                 # SES email sender
        └── sms.go                   # SNS SMS sender
```

## Prerequisites

Ensure the following before deploying:

- **terraform**: Version 1.5 or later
- **AWS CLI**: Authenticated with permissions to manage S3,
  CloudFront, ACM, Route 53, VPC, ECR, ECS, and RDS
- **Route 53 hosted zone**: An existing hosted zone for your
  domain
- **Domain name**: A registered domain name (or subdomain)
  you want to use for the app
- **Node.js**: Version 18 or later (to build the frontend)
- **pnpm**: Version 9 or later (package manager for the
  frontend)
- **Docker**: Required to build and push the backend image

> [!IMPORTANT]
> The frontend module requires an `aws.us_east_1` provider
> alias because CloudFront requires ACM certificates in that
> region. The backend module deploys to your primary region.

## Setup from scratch

Follow these steps to set up the POC environment from
scratch. Complete each step before moving on to the next.

**1. Register a domain and configure Route 53:**

Register a domain name (or use an existing one) and create
a Route 53 hosted zone. Update your domain registrar's
name servers to point to the Route 53 hosted zone.

**2. Configure terraform variables:**

```bash
cd poc/terraform/aws/environments/dev
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your domain and project
values.

**3. Deploy the infrastructure:**

```bash
cd poc/terraform/aws/environments/dev
terraform init
terraform plan
terraform apply
```

Wait for ACM certificate DNS validation to complete. This
requires your domain's name servers to point to Route 53.

**4. Verify SES domain identity:**

The infrastructure terraform in
`infra/terraform/aws/modules/poc/` creates the SES domain
identity, DKIM records, SPF, and DMARC configuration. After
applying, confirm that Route 53 contains the verification
records and that the SES console shows the domain as
"Verified."

> [!IMPORTANT]
> SES starts in sandbox mode. In sandbox mode, you can only
> send to verified email addresses. To send to any address,
> request production access in the AWS SES console.

**5. Verify SES sender and recipient email addresses
(sandbox mode only):**

While in SES sandbox mode, verify both the sender and
recipient email addresses in the SES console under
"Verified identities."

**6. Configure SNS for SMS:**

The infrastructure terraform sets up SNS SMS preferences
with a default monthly spend limit of $1. SMS works
without extra manual steps in supported regions. Check the
[AWS SNS SMS supported regions](https://docs.aws.amazon.com/sns/latest/dg/sns-supported-regions-countries.html)
for availability.

> [!IMPORTANT]
> Some countries require a registered sender ID or
> origination number before sending SMS. Check the
> [AWS SNS SMS requirements](https://docs.aws.amazon.com/sns/latest/dg/sns-supported-regions-countries.html)
> for your target country.

**7. Create the `.env.poc` file:**

```bash
cp .env.poc.sample .env.poc
```

Edit `.env.poc` with your values:

- **`SES_SENDER`**: A sender address on your verified
  domain (e.g., `noreply@mail.example.com`)
- **`SES_RECIPIENT`**: The recipient email address
  (verify in SES console when in sandbox mode)
- **`SNS_PHONE_NUMBER`**: The recipient phone number in
  E.164 format (e.g., `+81XXXXXXXXXX`)

**8. Deploy the application:**

```bash
make remote
```

This runs database migration, builds and deploys the
backend, and builds and deploys the frontend.

**9. Test SES and SNS messaging:**

```bash
make remote/send-email
make remote/send-sms
```

Both commands read their configuration from `.env.poc`
and send the message "hoge."

## Usage

### Configure variables

Copy the example variables file and fill in your values:

```bash
cd poc/terraform/aws/environments/dev
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values:

```hcl
project_name     = "poc"
domain_name      = "app.example.com"
hosted_zone_name = "example.com"
```

### Deploy the infrastructure

Initialize terraform and apply the configuration:

```bash
cd poc/terraform/aws/environments/dev
terraform init
terraform plan
terraform apply
```

> [!NOTE]
> The `apply` step creates an ACM certificate and waits for
> DNS validation to complete. If your domain's name servers
> do not point to the Route 53 hosted zone, the validation
> will time out. Verify your name servers before applying.

After a successful apply, terraform outputs these values:

- `s3_bucket_name`: The S3 bucket for uploading your React
  build
- `cloudfront_distribution_id`: The CloudFront distribution
  ID for cache invalidation
- `app_url`: The HTTPS URL for your app
- `ecr_repository_url`: The ECR URL for pushing backend
  images
- `alb_dns_name`: The ALB endpoint for the backend API
- `ecs_cluster_name`: The ECS cluster name
- `ecs_service_name`: The ECS service name

### Deploy everything

Run `make remote` from the project root to execute database
migration, build and deploy the backend, and build and
deploy the frontend in a single command:

```bash
make remote
```

This runs the following targets in order:

1. `remote/db/migrate` - runs database migrations via
   ECS Fargate
1. `remote/backend` - builds the Docker image, pushes to
   ECR, and updates the ECS service
1. `remote/frontend` - builds the React app, syncs to S3,
   and invalidates CloudFront

### Build and deploy the frontend

Build the React app from the `services/example-frontend-react-spa`
directory and sync the output to S3:

```bash
cd services/example-frontend-react-spa
pnpm install --frozen-lockfile
pnpm build

cd ../../poc/terraform/aws/environments/dev
BUCKET=$(terraform output -raw s3_bucket_name)
aws s3 sync ../../../../../../services/example-frontend-react-spa/dist "s3://$BUCKET/" --delete
```

> [!NOTE]
> The Vite build outputs to the `dist` directory (not
> `build`). Ensure you sync the correct directory.

### Invalidate the CloudFront cache

After uploading new files, invalidate the cache so
CloudFront serves the updated content:

```bash
cd poc/terraform/aws/environments/dev
DIST_ID=$(terraform output -raw cloudfront_distribution_id)
aws cloudfront create-invalidation \
  --distribution-id "$DIST_ID" \
  --paths "/*"
```

### Build and deploy the backend

Build the Docker image from the
`services/example-backend-golang-api` directory, push it to
ECR, and update the ECS service:

**1. Authenticate Docker with ECR:**

```bash
cd poc/terraform/aws/environments/dev
ECR_URL=$(terraform output -raw ecr_repository_url)
AWS_REGION=$(aws configure get region)
aws ecr get-login-password --region "$AWS_REGION" \
  | docker login --username AWS --password-stdin "$ECR_URL"
```

**2. Build and push the image:**

```bash
cd services/example-backend-golang-api
docker build --platform linux/amd64 -t example-backend-golang-api .
docker tag example-backend-golang-api:latest "$ECR_URL:latest"
docker push "$ECR_URL:latest"
```

> [!IMPORTANT]
> The `--platform linux/amd64` flag is required when building
> on Apple Silicon (ARM) or other non-x86 machines. ECS
> Fargate runs on `linux/amd64` and will fail to pull images
> built for a different architecture.

**3. Force a new deployment so ECS pulls the latest image:**

```bash
cd poc/terraform/aws/environments/dev
CLUSTER=$(terraform output -raw ecs_cluster_name)
SERVICE=$(terraform output -raw ecs_service_name)
aws ecs update-service \
  --cluster "$CLUSTER" \
  --service "$SERVICE" \
  --force-new-deployment
```

> [!NOTE]
> The backend container listens on port `8080` and exposes
> a health check at `/api/health`. The ALB target group
> monitors this endpoint.

### Send an email via SES

Send a test email with the message "hoge" using Amazon
Simple Email Service (SES). The values come from `.env.poc`:

```bash
make remote/send-email
```

Set the following variables in `.env.poc`:

- **`SES_SENDER`**: The verified sender email address.
  Must belong to a domain verified in SES
- **`SES_RECIPIENT`**: The recipient email address. In SES
  sandbox mode, this must also be a verified address

> [!NOTE]
> This command runs the Go CLI at
> `services/example-backend-golang-api/cmd/send-email`
> locally using your AWS credentials. The infrastructure
> terraform in `infra/terraform/aws/modules/poc/` manages
> SES domain verification and DKIM.

### Send an SMS via SNS

Send a test SMS with the message "hoge" using Amazon
Simple Notification Service (SNS). The value comes from
`.env.poc`:

```bash
make remote/send-sms
```

Set the following variable in `.env.poc`:

- **`SNS_PHONE_NUMBER`**: The recipient phone number in
  E.164 format (e.g., `+81XXXXXXXXXX` for Japan)

> [!NOTE]
> This command runs the Go CLI at
> `services/example-backend-golang-api/cmd/send-sms`
> locally using your AWS credentials. The infrastructure
> terraform in `infra/terraform/aws/modules/poc/` manages
> SNS SMS preferences and spend limits.

## Tear down

Remove all resources by running destroy from the dev
environment directory:

```bash
cd poc/terraform/aws/environments/dev
terraform destroy
```

> [!CAUTION]
> This deletes all resources including the S3 bucket and its
> objects, the CloudFront distribution, the ECS cluster and
> services, the ECR repository and images, the Aurora
> database, the VPC, the ACM certificate, and the Route 53
> records. This action cannot be undone.

## Troubleshooting

### Certificate validation hangs

If `terraform apply` gets stuck waiting for certificate
validation:

1. Confirm the Route 53 hosted zone contains the CNAME
   validation records that terraform created
1. Verify your domain's name servers point to the Route 53
   hosted zone with `dig NS <your-domain>`
1. Wait for DNS propagation after updating name servers
   (can take up to 48 hours)

### CloudFront returns 403 errors

If CloudFront returns 403 Forbidden when accessing the app:

1. Verify the S3 bucket contains the React build files
1. Confirm the bucket policy allows `s3:GetObject` from the
   CloudFront distribution ARN
1. Check that `index.html` exists at the root of the bucket

### ECS tasks fail with CannotPullContainerError

If ECS events show `CannotPullContainerError` or
`image Manifest does not contain descriptor matching platform`:

1. Rebuild the image with `--platform linux/amd64`:
   `docker build --platform linux/amd64 -t <image> .`
1. Push the new image to ECR
1. Force a new ECS deployment with
   `aws ecs update-service --cluster <cluster> --service <service> --force-new-deployment`

### ECS tasks keep restarting

If the ECS service shows tasks continuously stopping and
starting:

1. Check CloudWatch logs at `/ecs/<project>-<environment>-api`
   for application errors
1. Verify the health check endpoint (`/api/health`) returns
   a 200 response
1. Confirm the container port (`8080`) matches the ECS task
   definition and ALB target group
1. Ensure the ECR image was pushed successfully with
   `aws ecr describe-images --repository-name <repo-name>`
