SHELL := bash
.ONESHELL:
.DELETE_ON_ERROR:
.DEFAULT_GOAL := all
.SHELLFLAGS := -euo pipefail -c
MAKEFLAGS += --warn-undefined-variables
MAKEFLAGS += --no-builtin-rules

all: help

.PHONY: all

help: ## makeターゲットの一覧をヘルプとして表示
	@ egrep -h '\s##\s' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

.PHONY: help

tools/update: ## ツールの更新
	# Update package.json and pnpm-lock.yaml
	@ pnpm update --latest
	# Update .tflint.hcl
	@ bash scripts/bash/terraform/update_tflint_config.sh
	# Update pre-commit-config.yml
	@ pre-commit autoupdate
	@ bash scripts/bash/devcontainers/update_compose_tool_versions.sh
	# TBD:
	# - Update .env.tool-versions
	# - Update github actions external actions

.PHONY: tools/update

sync: ## ローカルのターゲットディレクトリにrsyncでファイルを同期 (TARGET_DIR必須)
	@test -n "$(TARGET_DIR)" || (echo "ERROR: TARGET_DIR is required. Usage: make sync TARGET_DIR=/path/to/target" && exit 1)
	@SOURCE_REPO_DIR="$(CURDIR)" TARGET_DIR="$(TARGET_DIR)" bash scripts/bash/github/workflows/sync_repo_create_pr.sh

.PHONY: sync

bats: ## bashのunit testを全実行
	@bats --pretty --recursive .

.PHONY: bats

kcov: ## bashのunit testのカバレッジを全実行
	@kcov --dump-summary --exclude-region=coverage-ignore-begin:coverage-ignore-end --include-path=./scripts ./coverage bats --recursive .
	@cat ./coverage/bats/coverage.json > tests/scripts/bash/coverage.json

.PHONY: kcov

sops/encrypt: ## sops: secretsファイルを暗号化 (SOPS_KMS_ARN)
	sops encrypt secrets.sops.yml > secrets.sops.enc.yml
	sops encrypt secrets.github-actions.sops.yml > secrets.github-actions.sops.enc.yml
	sops encrypt secrets.users.sops.yml > secrets.users.sops.enc.yml

.PHONY: sops/encrypt

sops/decrypt: ## sops: secretsファイルを復号化 (SOPS_KMS_ARN)
	sops decrypt secrets.sops.enc.yml > secrets.sops.yml
	sops decrypt secrets.github-actions.sops.enc.yml > secrets.github-actions.sops.yml
	sops decrypt secrets.users.sops.enc.yml > secrets.users.sops.yml

.PHONY: sops/decrypt

sops/org-encrypt: ## sops: org secretsファイルを暗号化 (SOPS_PLATFORM_KMS_ARN)
	export SOPS_KMS_ARN="$${SOPS_PLATFORM_KMS_ARN}"
	sops encrypt secrets.org.github-actions.sops.yml > secrets.org.github-actions.sops.enc.yml

.PHONY: sops/org-encrypt

sops/org-decrypt: ## sops: org secretsファイルを復号化 (SOPS_PLATFORM_KMS_ARN)
	export SOPS_KMS_ARN="$${SOPS_PLATFORM_KMS_ARN}"
	sops decrypt secrets.org.github-actions.sops.enc.yml > secrets.org.github-actions.sops.yml

.PHONY: sops/org-decrypt

slack/validate: ## slack: manifestのバリデーション
	@slack manifest validate --file infra/slack/manifest.yml

.PHONY: slack/validate

slack/create: ## slack: manifestからSlackアプリを新規作成
	@slack manifest create --file infra/slack/manifest.yml

.PHONY: slack/create

slack/update: ## slack: 既存Slackアプリのmanifestを更新 (SLACK_APP_ID必須)
	@test -n "$(SLACK_APP_ID)" || (echo "ERROR: SLACK_APP_ID is required. Usage: make slack/update SLACK_APP_ID=A0XXXXXXXXX" && exit 1)
	@slack manifest update --app $(SLACK_APP_ID) --file infra/slack/manifest.yml

.PHONY: slack/update

local: ## ローカル開発: backendをdocker composeで起動し、frontendをVite devサーバーでブラウザで開く
	@trap 'docker compose -f ./services/compose.yml down' EXIT INT TERM
	docker compose -f ./services/compose.yml up --build --wait -d backend
	pnpm -C services/example-frontend-react-spa install && pnpm -C services/example-frontend-react-spa run dev

.PHONY: local

local/clean: ## docker composeのリソースを削除
	@docker compose -f ./services/compose.yml down --volumes --rmi local

.PHONY: local/clean

TERRAFORM_DIR := poc/terraform/aws/environments/dev
-include .env.poc

remote: remote/db/migrate remote/backend remote/frontend ## リモートデプロイ: DBマイグレーション実行後、サンプルアプリ(frontend & backend)をAWSにデプロイ

.PHONY: remote

remote/frontend: ## リモートデプロイ: frontendをビルドしてS3にデプロイし、CloudFrontをinvalidate
	@echo "==> Building frontend..."
	pnpm -C services/example-frontend-react-spa install
	pnpm -C services/example-frontend-react-spa build
	$(eval S3_BUCKET := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw s3_bucket_name))
	$(eval CF_DIST_ID := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw cloudfront_distribution_id))
	@echo "==> Deploying frontend to S3 (bucket: $(S3_BUCKET))..."
	aws s3 sync ./services/example-frontend-react-spa/dist/assets "s3://$(S3_BUCKET)/assets" \
		--cache-control "public, max-age=31536000, immutable"
	aws s3 sync ./services/example-frontend-react-spa/dist "s3://$(S3_BUCKET)" \
		--delete \
		--cache-control "public, max-age=0, must-revalidate" \
		--exclude "assets/*"
	@echo "==> Invalidating CloudFront cache (distribution: $(CF_DIST_ID))..."
	INVALIDATION_ID=$$(aws cloudfront create-invalidation \
		--distribution-id "$(CF_DIST_ID)" \
		--paths "/*" \
		--query "Invalidation.Id" \
		--output text) && \
	echo "Waiting for CloudFront invalidation $${INVALIDATION_ID} to complete..." && \
	aws cloudfront wait invalidation-completed \
		--distribution-id "$(CF_DIST_ID)" \
		--id "$${INVALIDATION_ID}"
	@echo "==> Frontend deployment complete."

.PHONY: remote/frontend

remote/backend: ## リモートデプロイ: backendをビルドしてECRにpushし、ECSを更新
	$(eval ECR_REPO_URL := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw ecr_repository_url))
	$(eval ECS_CLUSTER := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw ecs_cluster_name))
	$(eval ECS_SERVICE := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw ecs_service_name))
	$(eval AWS_REGION := $(shell echo $(ECR_REPO_URL) | sed 's/.*\.dkr\.ecr\.\(.*\)\.amazonaws\.com.*/\1/'))
	$(eval ECR_REGISTRY := $(shell echo $(ECR_REPO_URL) | cut -d'/' -f1))
	@echo "==> Authenticating Docker to ECR (registry: $(ECR_REGISTRY))..."
	aws ecr get-login-password --region "$(AWS_REGION)" | docker login --username AWS --password-stdin "$(ECR_REGISTRY)"
	@echo "==> Building backend Docker image..."
	docker build --platform linux/amd64 --tag "$(ECR_REPO_URL):latest" ./services/example-backend-golang-api
	@echo "==> Pushing image to ECR ($(ECR_REPO_URL):latest)..."
	docker push "$(ECR_REPO_URL):latest"
	@echo "==> Updating ECS service (cluster: $(ECS_CLUSTER), service: $(ECS_SERVICE))..."
	aws ecs update-service \
		--cluster "$(ECS_CLUSTER)" \
		--service "$(ECS_SERVICE)" \
		--force-new-deployment \
		--region "$(AWS_REGION)" \
		--no-cli-pager
	@echo "==> Waiting for ECS service to stabilize..."
	aws ecs wait services-stable \
		--cluster "$(ECS_CLUSTER)" \
		--services "$(ECS_SERVICE)" \
		--region "$(AWS_REGION)"
	@echo "==> Backend deployment complete."

.PHONY: remote/backend

remote/batch: ## リモートデプロイ: batchイメージをビルドしてECRにpush
	$(eval BATCH_ECR_REPO_URL := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw batch_ecr_repository_url))
	$(eval AWS_REGION := $(shell echo $(BATCH_ECR_REPO_URL) | sed 's/.*\.dkr\.ecr\.\(.*\)\.amazonaws\.com.*/\1/'))
	$(eval ECR_REGISTRY := $(shell echo $(BATCH_ECR_REPO_URL) | cut -d'/' -f1))
	@echo "==> Authenticating Docker to ECR (registry: $(ECR_REGISTRY))..."
	aws ecr get-login-password --region "$(AWS_REGION)" | docker login --username AWS --password-stdin "$(ECR_REGISTRY)"
	@echo "==> Building batch Docker image..."
	docker build --platform linux/amd64 --tag "$(BATCH_ECR_REPO_URL):latest" ./services/example-backend-golang-batch
	@echo "==> Pushing image to ECR ($(BATCH_ECR_REPO_URL):latest)..."
	docker push "$(BATCH_ECR_REPO_URL):latest"
	@echo "==> Batch image push complete."

.PHONY: remote/batch

remote/send-email: remote/batch ## リモート環境: ECS Fargateタスクでメール送信 (.env.poc の SES_SENDER, SES_RECIPIENT を使用)
	@test -n "$(SES_SENDER)" || (echo "ERROR: SES_SENDER is required. Set it in .env.poc (see .env.poc.sample)" && exit 1)
	@test -n "$(SES_RECIPIENT)" || (echo "ERROR: SES_RECIPIENT is required. Set it in .env.poc (see .env.poc.sample)" && exit 1)
	$(eval BATCH_ECS_CLUSTER_ARN := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw batch_ecs_cluster_arn))
	$(eval SEND_EMAIL_TASK_DEF := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw send_email_task_definition_arn))
	$(eval PRIVATE_SUBNETS := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw private_subnet_ids))
	$(eval BATCH_SG := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw batch_security_group_id))
	$(eval BATCH_ECR_REPO_URL := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw batch_ecr_repository_url))
	$(eval AWS_REGION := $(shell echo $(BATCH_ECR_REPO_URL) | sed 's/.*\.dkr\.ecr\.\(.*\)\.amazonaws\.com.*/\1/'))
	@echo "==> Running send-email ECS task..."
	TASK_ARN=$$(aws ecs run-task \
		--cluster "$(BATCH_ECS_CLUSTER_ARN)" \
		--task-definition "$(SEND_EMAIL_TASK_DEF)" \
		--launch-type FARGATE \
		--network-configuration "awsvpcConfiguration={subnets=[$(PRIVATE_SUBNETS)],securityGroups=[$(BATCH_SG)],assignPublicIp=DISABLED}" \
		--overrides '{"containerOverrides":[{"name":"send-email","environment":[{"name":"SES_SENDER","value":"$(SES_SENDER)"},{"name":"SES_RECIPIENT","value":"$(SES_RECIPIENT)"}]}]}' \
		--region "$(AWS_REGION)" \
		--query "tasks[0].taskArn" \
		--output text) && \
	echo "Send-email task started: $${TASK_ARN}" && \
	echo "==> Waiting for send-email task to complete..." && \
	aws ecs wait tasks-stopped \
		--cluster "$(BATCH_ECS_CLUSTER_ARN)" \
		--tasks "$${TASK_ARN}" \
		--region "$(AWS_REGION)" && \
	EXIT_CODE=$$(aws ecs describe-tasks \
		--cluster "$(BATCH_ECS_CLUSTER_ARN)" \
		--tasks "$${TASK_ARN}" \
		--region "$(AWS_REGION)" \
		--query "tasks[0].containers[0].exitCode" \
		--output text) && \
	echo "Send-email task exit code: $${EXIT_CODE}" && \
	if [ "$${EXIT_CODE}" != "0" ]; then \
		echo "ERROR: Send-email failed. Check CloudWatch logs." >&2; \
		exit 1; \
	fi
	@echo "==> Email sent."

.PHONY: remote/send-email

remote/send-sms: remote/batch ## リモート環境: ECS Fargateタスクでメール送信 (.env.poc の SNS_PHONE_NUMBER を使用, E.164形式)
	@test -n "$(SNS_PHONE_NUMBER)" || (echo "ERROR: SNS_PHONE_NUMBER is required (E.164 format). Set it in .env.poc (see .env.poc.sample)" && exit 1)
	$(eval BATCH_ECS_CLUSTER_ARN := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw batch_ecs_cluster_arn))
	$(eval SEND_SMS_TASK_DEF := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw send_sms_task_definition_arn))
	$(eval PRIVATE_SUBNETS := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw private_subnet_ids))
	$(eval BATCH_SG := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw batch_security_group_id))
	$(eval BATCH_ECR_REPO_URL := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw batch_ecr_repository_url))
	$(eval AWS_REGION := $(shell echo $(BATCH_ECR_REPO_URL) | sed 's/.*\.dkr\.ecr\.\(.*\)\.amazonaws\.com.*/\1/'))
	@echo "==> Running send-sms ECS task..."
	TASK_ARN=$$(aws ecs run-task \
		--cluster "$(BATCH_ECS_CLUSTER_ARN)" \
		--task-definition "$(SEND_SMS_TASK_DEF)" \
		--launch-type FARGATE \
		--network-configuration "awsvpcConfiguration={subnets=[$(PRIVATE_SUBNETS)],securityGroups=[$(BATCH_SG)],assignPublicIp=DISABLED}" \
		--overrides '{"containerOverrides":[{"name":"send-sms","environment":[{"name":"SNS_PHONE_NUMBER","value":"$(SNS_PHONE_NUMBER)"}]}]}' \
		--region "$(AWS_REGION)" \
		--query "tasks[0].taskArn" \
		--output text) && \
	echo "Send-sms task started: $${TASK_ARN}" && \
	echo "==> Waiting for send-sms task to complete..." && \
	aws ecs wait tasks-stopped \
		--cluster "$(BATCH_ECS_CLUSTER_ARN)" \
		--tasks "$${TASK_ARN}" \
		--region "$(AWS_REGION)" && \
	EXIT_CODE=$$(aws ecs describe-tasks \
		--cluster "$(BATCH_ECS_CLUSTER_ARN)" \
		--tasks "$${TASK_ARN}" \
		--region "$(AWS_REGION)" \
		--query "tasks[0].containers[0].exitCode" \
		--output text) && \
	echo "Send-sms task exit code: $${EXIT_CODE}" && \
	if [ "$${EXIT_CODE}" != "0" ]; then \
		echo "ERROR: Send-sms failed. Check CloudWatch logs." >&2; \
		exit 1; \
	fi
	@echo "==> SMS sent."

.PHONY: remote/send-sms

e2e: ## e2e: docker composeでe2eテストを実行
	@docker compose -f ./services/compose.yml up --build --abort-on-container-exit --exit-code-from playwright

.PHONY: e2e

remote/db/migrate: ## リモート環境: ECS Fargateタスクでdbmateマイグレーションを実行
	$(eval ECR_REPO_URL := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw ecr_repository_url))
	$(eval ECS_CLUSTER_ARN := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw ecs_cluster_arn))
	$(eval MIGRATION_TASK_DEF := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw migration_task_definition_arn))
	$(eval PRIVATE_SUBNETS := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw private_subnet_ids))
	$(eval ECS_SG := $(shell terraform -chdir=$(TERRAFORM_DIR) output -raw ecs_security_group_id))
	$(eval AWS_REGION := $(shell echo $(ECR_REPO_URL) | sed 's/.*\.dkr\.ecr\.\(.*\)\.amazonaws\.com.*/\1/'))
	$(eval ECR_REGISTRY := $(shell echo $(ECR_REPO_URL) | cut -d'/' -f1))
	@echo "==> Authenticating Docker to ECR..."
	aws ecr get-login-password --region "$(AWS_REGION)" | docker login --username AWS --password-stdin "$(ECR_REGISTRY)"
	@echo "==> Building migration Docker image..."
	docker build --platform linux/amd64 \
		--tag "$(ECR_REPO_URL):migration" \
		--file ./services/example-backend-golang-api/Dockerfile.migration \
		./services/example-backend-golang-api
	@echo "==> Pushing migration image to ECR ($(ECR_REPO_URL):migration)..."
	docker push "$(ECR_REPO_URL):migration"
	@echo "==> Running migration ECS task..."
	TASK_ARN=$$(aws ecs run-task \
		--cluster "$(ECS_CLUSTER_ARN)" \
		--task-definition "$(MIGRATION_TASK_DEF)" \
		--launch-type FARGATE \
		--network-configuration "awsvpcConfiguration={subnets=[$(PRIVATE_SUBNETS)],securityGroups=[$(ECS_SG)],assignPublicIp=DISABLED}" \
		--region "$(AWS_REGION)" \
		--query "tasks[0].taskArn" \
		--output text) && \
	echo "Migration task started: $${TASK_ARN}" && \
	echo "==> Waiting for migration task to complete..." && \
	aws ecs wait tasks-stopped \
		--cluster "$(ECS_CLUSTER_ARN)" \
		--tasks "$${TASK_ARN}" \
		--region "$(AWS_REGION)" && \
	EXIT_CODE=$$(aws ecs describe-tasks \
		--cluster "$(ECS_CLUSTER_ARN)" \
		--tasks "$${TASK_ARN}" \
		--region "$(AWS_REGION)" \
		--query "tasks[0].containers[0].exitCode" \
		--output text) && \
	echo "Migration task exit code: $${EXIT_CODE}" && \
	if [ "$${EXIT_CODE}" != "0" ]; then \
		echo "ERROR: Migration failed. Check CloudWatch logs at /ecs/poc-dev-migration" >&2; \
		exit 1; \
	fi
	@echo "==> Database migration complete."

.PHONY: remote/db/migrate

remote/destroy: ## リモート環境のPoCリソースをすべて破棄
	@echo "==> Destroying all PoC resources..."
	terraform -chdir=$(TERRAFORM_DIR) destroy -auto-approve
	@echo "==> Destroy complete."

.PHONY: remote/destroy

devcontainer/build-devops-slim: ## devcontainer: devops-slimのbuild
	@docker build --tag devops-slim:latest --file .devcontainer/devops-slim/Dockerfile .

devcontainer/run-devops-slim: devcontainer/build-devops-slim ## devcontainer: devops-slimのrun
	@docker run --rm --interactive --tty devops-slim:latest

devcontainer/build-devops-sensible: ## devcontainer: devops-sensibleのbuild
	@bash .devcontainer/common/scripts/lifecycle/initialize_command.sh
	@export COMPOSE_BAKE=true
	@docker compose -f ./.devcontainer/common/compose.yml build devops-sensible

devcontainer/run-devops-sensible: devcontainer/build-devops-sensible ## devcontainer: devops-sensibleのrun
	@docker compose -f ./.devcontainer/common/compose.yml run --rm --interactive --tty devops-sensible bash
