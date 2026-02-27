# project-a

Internal Developer Platform(内部開発者向けプラットフォーム)
![Internal Developer Platform Overview](/docs/images/001-idp-overview.png)

[![coverage](https://img.shields.io/badge/coverage-100.00%25-yellowgreen)](https://github.com/my-org/project-a/blob/dev/tests/scripts/bash/coverage.json)

## What is IDP?

[![what-is-idp](/docs/images/002-what-is-idp.png)](https://www.youtube.com/watch?v=2Nrlkn-km5A&pp=ygUbaW50ZXJuYWwgZGV2ZWxvcGVyIHBsYXRmb3Jt0gcJCYQJAYcqIYzv)

- TLDW; DevOpsのDevに集中したいんだけどOpsの部分って全部一緒でよくない？ポチっとなでそこらへん全部できたらもう最高

## How to use IDP

- 基本的に各事業チームがIDPから導入したいコンポーネント(workflows、scripts、IaC、他)・共通方針を選択し、コンポーネントであれば手順書に従い、共通方針であればそれを利用することを周知することで適応する(いわゆるセルフサービス)
  - コンポーネントと共通方針がセット(依存関係)になっているものが多い点に留意
  - Platform Teamに依頼することで導入の支援を得られる(いわゆるEnabling Team)
  - どのコンポーネントをどのタイミングで導入・適応するかは各事業チームに委ねられる
    - どのコンポーネントも利用せず、すべて自前で用意することも選択肢となる
- 基本的にすべてのコンポーネント・共通方針を利用・適応することを推奨
  - そうすることにより事業チームはDevOpsのDev部分のみに集中してOps部分の責務・管理をPlatform Teamに委任する
- Platformチームは各事業チームから受けたコンポーネント・共通方針へのフィードバック(変更依頼・変更)をもとにして、GitHub Issuesを当repositoryへ作成し改善を進める

## Directory Structure

> [!NOTE]
> リリース済みで安定稼働が認められたディレクトリ・ファイル群のみの説明

```text
.
├── .devcontainer # 開発環境のコード化
│   ├── common # 共通ファイル群
│   │   ├── scripts # devcontainer用のbashスクリプト群
│   │   │   └── lifecycle # devcontainerのライフサイクルスクリプト
│   │   ├── .bash_history.sample # devcontainerの初期コマンド履歴用ファイル
│   │   ├── .bashrc # devcontainerで自動的に読み込まれる.bashrc
│   │   ├── .env.devcontainer # devcontainerに限った環境変数を管理する
│   │   ├── Dockerfile # devcontainer用の共通Dockerfile
│   │   ├── compose.personal.override.yml
│   │   ├── compose.personal.override.yml.sample # 個人用のComposeオーバーライド設定のサンプル
│   │   └── compose.yml # devcontainer用のComposeファイル
│   ├── devops-sensible
│   │   └── devcontainer.json
│   ├── devops-slim
│   │   ├── Dockerfile
│   │   └── devcontainer.json
│   └── README.md
├── .github
│   ├── ISSUE_TEMPLATE
│   │   ├── 01-stream-aligned-team-support-ticket.yml
│   │   ├── 02-sre-task.yml
│   │   ├── 03-sre-task-icebox.yml
│   │   ├── 05-idp-feature.yml
│   │   ├── 06-idp-docs.yml
│   │   ├── 06-idp-icebox.yml
│   │   ├── 07-idp-icebox-github-mobile.md
│   │   └── config.yml
│   ├── PULL_REQUEST_TEMPLATE
│   │   ├── 01-general-ja.md
│   │   ├── 02-general-en.md
│   │   ├── 03-docs-ja.md
│   │   └── 04-docs-en.md
│   ├── actions
│   │   └── setup
│   │       ├── node
│   │       │   └── action.yml
│   │       ├── path
│   │       │   └── action.yml
│   │       ├── terragrunt
│   │       │   └── action.yml
│   │       └── tool-versions
│   │           └── action.yml
│   ├── instructions
│   │   ├── bash.instructions.md
│   │   ├── bats.instructions.md
│   │   ├── general.instructions.md
│   │   ├── github-actions.instructions.md
│   │   └── markdown.instructions.md
│   ├── prompts
│   │   ├── fix-all-bash.prompt.md
│   │   ├── fix-all-docs.prompt.md
│   │   ├── fix-all-github-actions.prompt.md
│   │   └── pr-description.prompt.md
│   ├── workflows
│   │   ├── 001-cd-release-please.yml
│   │   ├── 101-ci-terraform.yml
│   │   ├── 102-ci-k8s.yml
│   │   ├── 103-ci-docs.yml
│   │   ├── 104-ci-shell.yml
│   │   ├── 105-ci-dockerfile.yml
│   │   ├── 106-ci-json.yml
│   │   ├── 107-ci-yaml.yml
│   │   ├── 108-ci-graphql.yml
│   │   ├── 109-ci-toml.yml
│   │   ├── 199-ci-common.yml
│   │   ├── 201-utils-on-issue-create.yml
│   │   ├── 202-utils-on-issue-typed.yml
│   │   ├── 203-utils-on-branch-create.yml
│   │   ├── 204-utils-on-pr-create.yml
│   │   ├── 205-utils-on-pr-review-requested.yml
│   │   ├── 301-orgs-issues-create-recommended-types.yml
│   │   ├── 302-orgs-issues-create-type.yml
│   │   ├── 303-orgs-issues-update-type.yml
│   │   └── 304-orgs-issues-delete-type.yml
│   ├── .copilot-commit-message-instructions.md
│   ├── .copilot-pr-instructions.md
│   ├── CODEOWNERS
│   ├── PULL_REQUEST_TEMPLATE.md
│   ├── actionlint.yml
│   ├── auto-assign.yml
│   ├── dependabot.yml
│   ├── issue-labeler.yml
│   └── pr-labeler.yml
├── .vscode
│   ├── extensions.json
│   ├── project.code-workspace.sample
│   ├── keybindings.json
│   ├── mcp.json
│   ├── settings.json
│   └── user-settings.json
├── docs
│   ├── conventions
│   │   ├── git-branch-naming.md
│   │   └── git-commit-message.md
│   ├── images
│   │   ├── 001-idp-overview.png
│   │   ├── 002-what-is-idp.png
│   │   ├── 003-issue-template-projects-field.png
│   │   ├── 101-vscode-copilot-git-commit-message-001.png
│   │   ├── 101-vscode-copilot-git-commit-message-002.png
│   │   ├── 102-vscode-copilot-pr-001.png
│   │   ├── 102-vscode-copilot-pr-002.png
│   │   ├── 102-vscode-copilot-pr-003.png
│   │   ├── 102-vscode-copilot-pr-004.png
│   │   ├── 102-vscode-copilot-pr-005.png
│   │   ├── 102-vscode-copilot-pr-006.png
│   │   ├── 102-vscode-copilot-pr-007.png
│   │   ├── 201-github-saved-reply-001.png
│   │   ├── 201-github-saved-reply-002.png
│   │   ├── 201-github-saved-reply-003.png
│   │   ├── 201-github-saved-reply-004.png
│   │   └── 201-github-saved-reply-005.png
│   ├── manuals
│   │   ├── 001-devcontainer-setup.md
│   │   ├── 002-macos-local-setup.md
│   │   ├── 101-vscode-copilot-git-commit-message.md
│   │   ├── 102-vscode-copilot-pr.md
│   │   └── 201-github-lgtm-and-saved-reply.md
│   ├── standards
│   │   ├── project-management.md
│   │   └── release.md
│   └── style-guide
│       ├── bash.md
│       ├── bats.md
│       ├── github-actions.md
│       ├── markdown.md
│       └── terraform.draft.md
├── infra
│   ├── probot
│   │   ├── cicd
│   │   │   ├── .env.sample
│   │   │   └── app.yml
│   │   └── idp
│   │       ├── .env.sample
│   │       └── app.yml
│   ├── slack
│   │   └── manifest.yml
│   └── terraform
│       ├── aws
│       │   ├── environments
│       │   │   ├── dev
│       │   │   │   └── init
│       │   │   │       ├── .terraform.lock.hcl
│       │   │   │       ├── data_common.tf -> ../../../../../../infra/terraform/shared/data_common.tf
│       │   │   │       ├── locals_common.tf -> ../../../../../../infra/terraform/shared/locals_common.tf
│       │   │   │       ├── main.tf
│       │   │   │       ├── provider.tf -> ../../../../../../infra/terraform/aws/shared/provider.tf
│       │   │   │       ├── terragrunt.hcl
│       │   │   │       ├── variables_aws.tf -> ../../../../../../infra/terraform/aws/shared/variables_aws.tf
│       │   │   │       ├── variables_common.tf -> ../../../../../../infra/terraform/shared/variables_common.tf
│       │   │   │       └── versions.tf
│       │   │   └── sdbx
│       │   │       └── init
│       │   │           ├── .terraform.lock.hcl
│       │   │           ├── data_common.tf -> ../../../../../../infra/terraform/shared/data_common.tf
│       │   │           ├── locals_common.tf -> ../../../../../../infra/terraform/shared/locals_common.tf
│       │   │           ├── main.tf
│       │   │           ├── provider.tf -> ../../../../../../infra/terraform/aws/shared/provider.tf
│       │   │           ├── terragrunt.hcl
│       │   │           ├── variables_aws.tf -> ../../../../../../infra/terraform/aws/shared/variables_aws.tf
│       │   │           ├── variables_common.tf -> ../../../../../../infra/terraform/shared/variables_common.tf
│       │   │           └── versions.tf
│       │   ├── modules
│       │   │   └── init
│       │   │       ├── tests
│       │   │       │   ├── dynamodb.unit.tftest.hcl
│       │   │       │   ├── iam.unit.tftest.hcl
│       │   │       │   ├── s3.unit.tftest.hcl
│       │   │       │   └── test.auto.tfvars
│       │   │       ├── data_common.tf -> ../../../../../infra/terraform/shared/data_common.tf
│       │   │       ├── dynamodb.tf
│       │   │       ├── iam.tf
│       │   │       ├── kms.tf
│       │   │       ├── locals_common.tf -> ../../../../../infra/terraform/shared/locals_common.tf
│       │   │       ├── provider.tf -> ../../../../../infra/terraform/aws/shared/provider.tf
│       │   │       ├── s3.tf
│       │   │       ├── terragrunt.hcl
│       │   │       ├── variables_aws.tf -> ../../../../../infra/terraform/aws/shared/variables_aws.tf
│       │   │       └── variables_common.tf -> ../../../../../infra/terraform/shared/variables_common.tf
│       │   └── shared
│       │       ├── templatefile
│       │       │   ├── init
│       │       │   │   └── import.tf.tftpl
│       │       │   └── versions.tf.tftpl
│       │       ├── .terraform.lock.hcl
│       │       ├── provider.tf
│       │       └── variables_aws.tf
│       ├── github
│       │   ├── environments
│       │   │   └── dev
│       │   │       └── repository
│       │   │           ├── .repository.auto.tfvars
│       │   │           ├── main.tf
│       │   │           └── terragrunt.hcl
│       │   ├── modules
│       │   │   └── repository
│       │   │       ├── actions.tf
│       │   │       ├── app.tf
│       │   │       ├── provider.tf
│       │   │       ├── repository.tf
│       │   │       └── rulesets.tf
│       │   └── shared
│       │       ├── templatefile
│       │       │   ├── repository
│       │       │   │   └── import.tf.tftpl
│       │       │   └── versions.tf.tftpl
│       │       ├── provider.tf
│       │       └── variables_github.tf
│       └── shared
│           ├── .terraform.lock.hcl
│           ├── data_common.tf
│           ├── locals_common.tf
│           ├── root.hcl
│           └── variables_common.tf
├── scripts
│   └── bash
│       ├── devcontainers
│       │   └── update_compose_tool_versions.sh
│       ├── git
│       │   └── fetch_newest_gitignore_templates.sh
│       ├── github
│       │   ├── actions
│       │   │   ├── check_if_string_contains_japanese.sh
│       │   │   ├── extract_issue_number_from_branch_name.sh
│       │   │   ├── set_owner_repo_vars.sh
│       │   │   ├── source_env_tool_versions.sh
│       │   │   └── validate_branch_name.sh
│       │   └── workflows
│       │       ├── graphql
│       │       │   ├── issue_type
│       │       │   │   ├── create_issue_type.graphql
│       │       │   │   ├── delete_issue_type.graphql
│       │       │   │   ├── get_issue_type.graphql
│       │       │   │   └── update_issue_type.graphql
│       │       │   └── project
│       │       │       ├── get_project_items.graphql
│       │       │       ├── get_project_status.graphql
│       │       │       └── update_project_item_status.graphql
│       │       ├── issues_comment_branch_creation_commands.sh
│       │       ├── orgs_crud_issue_type.sh
│       │       ├── pr_body_add_job_summary_badge.sh
│       │       ├── pr_change_title_using_branch_name.sh
│       │       └── projects_update_status.sh
│       ├── k8s
│       │   └── helmfmt.sh
│       ├── lib
│       │   ├── badge.sh
│       │   ├── dotenv.sh
│       │   ├── log.sh
│       │   └── validations.sh
│       ├── terraform
│       │   └── update_tflint_config.sh
│       └── vscode
│           └── bash_ide_run_explainshell.sh
├── tests
│   └── scripts
│       └── bash
│           ├── github
│           │   ├── actions
│           │   │   ├── check_if_string_contains_japanese.bats
│           │   │   ├── extract_issue_number_from_branch_name.bats
│           │   │   ├── set_owner_repo_vars.bats
│           │   │   ├── setup_suite.bash
│           │   │   ├── source_env_tool_versions.bats
│           │   │   └── validate_branch_name.bats
│           │   └── workflows
│           │       ├── fixtures
│           │       │   ├── error
│           │       │   │   └── bad_credentials.json
│           │       │   ├── issue_type
│           │       │   │   ├── create_issue_type_response.json
│           │       │   │   ├── delete_issue_type_response.json
│           │       │   │   ├── extracted_issue_type.json
│           │       │   │   ├── get_issue_type_after_create_response.json
│           │       │   │   ├── get_issue_type_empty_response.json
│           │       │   │   ├── get_issue_type_response.json
│           │       │   │   └── update_issue_type_response.json
│           │       │   ├── project
│           │       │   │   ├── get_project_items_response_no_project.json
│           │       │   │   ├── get_project_items_response_with_closed_project.json
│           │       │   │   ├── get_project_items_response_with_project.json
│           │       │   │   ├── get_project_status_empty_response.json
│           │       │   │   ├── get_project_status_response_no_test_data.json
│           │       │   │   ├── get_project_status_response_with_test_data.json
│           │       │   │   ├── project_node.json
│           │       │   │   ├── status_node.json
│           │       │   │   ├── status_option.json
│           │       │   │   ├── status_options.json
│           │       │   │   └── update_project_item_status_response.json
│           │       │   └── project_status
│           │       ├── issues_comment_branch_creation_commands.bats
│           │       ├── orgs_crud_issue_type.bats
│           │       ├── pr_body_add_job_summary_badge.bats
│           │       ├── pr_change_title_using_branch_name.bats
│           │       ├── projects_update_status.bats
│           │       └── setup_suite.bash
│           ├── k8s
│           │   └── helmfmt.bats
│           ├── lib
│           │   ├── dotenv.bats
│           │   ├── log.bats
│           │   ├── setup_suite.bash
│           │   └── validations.bats
│           └── coverage.json
├── .commitlintrc.yml
├── .cspell-dict.txt
├── .ecrc
├── .editorconfig
├── .env.sample
├── .env.tool-versions
├── .gitattributes
├── .gitignore
├── .hadolint.yml
├── .ls-lint.yml
├── .markdownlint.yml
├── .pre-commit-config.yaml
├── .prettierrc
├── .proselintrc.json
├── .release-please-manifest.json
├── .shellcheckrc
├── .taplo.toml
├── .textlintrc.yml
├── .tflint.hcl
├── .tools.json
├── .trivyignore
├── Makefile
├── README.md
├── biome.jsonc
├── cspell.json
├── eslint.config.mjs
├── package.json
├── pnpm-lock.yaml
├── release-please-config.json
├── ruff.toml
├── secrets.sops.yml.sample
├── starship.toml
└── trivy.yaml
```

## ロードマップ

- 大目的はマンパワーで全事業チームのインフラを1チームだけで対応することをやめて完全にセルフサービス化することであるものの、いきなりの達成は無理な話であるため段階的にマンパワーでの対応を廃止していく
- 初期段階では主に各プロダクトの共通監視基盤の構築、共通非機能要件(セキュリティ、監視など)の策定、IaCや自動化スクリプトの共通化の推進の作業に使うファイル群を作成・管理しながらマンパワーでのインフラ対応は継続していく
- 究極的には完全なインフラのセルフサービス化を完了させ、コーディング規約などのStandardsの集約、共通コンポーネントの開発(CI/CD callee workflowなど)、開発者が利用するポータルとしての機能の強化へとシフトしていくことを目的とする

## 管理対象

- テンプレート群
  - 設定ファイル
    - e.g. .gitignore, .markdownlint.yaml, .editorconfig, etc.
  - IaC
    - e.g. terraform, helm, ansible etc.
  - CI/CD
    - e.g. GitHub Actions, ArgoCD, etc.
  - 自動化スクリプト
    - e.g. shell scripts, python scripts, etc.
  - Dev Environments as Code
    - e.g. devcontainer, docker-compose, etc.
- ドキュメント群
  - ADRs - さまざまな意思決定(アーキテクチャ、技術選定、ディレクトリ構成)の記録
  - NFRs - 非機能要件(セキュリティ、パフォーマンス、可用性など)の定義
  - Standards - さまざまな標準(規約、ツール、など)の策定
  - Instructions - AIへの指示に関するファイル群

## 実装: 大方針

- 一度2つ以上の事業チームに配布した実装は修正が極めて困難となるため、必ず1事業チームにパイロットしてもらい、改善して品質を極限まで高めたうえで2つ目の事業チームに展開する
- テストコードのない実装のマージ禁止
- 他の実装と比較して一貫性のない実装はマージ禁止
- 基本的に`docs/{adr,nfr,style-guide}/**.md`, `.github/instructions/*.md`, `.github/.copilot*-instructions.md`などにナレッジを貯めながらGitHub Copilot Agent modeに作業させながら進めていく
- 細かくてもとにかく`docs/adr/**.md`にさまざまな意思決定を記録していく
- 細かくてもとにかく`docs/nfr/**.md`にさまざまなやる理由を記録していく
- 標準となるコーディング規約や運用ルールなどは`docs/style-guide/**.md`, `docs/conventions/**.md`などに記載していく
- 意思決定はSociocracy 3.0をベースに行なっていく
  - 異論(Objection)があればPRにコメントする
  - 異論がすべて解決され、PRがマージされた意思決定はチームで同意したこととする
  - PRがマージされた後でも異論は認められる
- 基本的に開発環境構築の作業はすべてdevcontainerをベースにコード化していくことで自動化とオンボーディング作業の簡略化を図る
- あらゆるツールなどのバージョンは固定していき、ローカル開発環境、GitHub Actions、k8sで同じバージョンファイルを参照して完全なバージョン固定を目指していく
- DevSecOpsのベストプラクティスに倣い、なるべく初期からリンター、フォーマッター、セキュリティチェックツールの導入を推進する
- 1 commitは5ファイル以下、500文字以内を目安にする
  - 1 commitごとにVS Code InsidersのSOURCE CONTROLサイドバーからCopilot Code Review, Generate Commit Message with Copilotをクリックする
- PRはGitHub Pull Requests拡張のGitHub PULL REQUESTサイドバーから作成し、Generate with Copilotをクリックして作成する
- 1 PRは10ファイル以下、1500文字以内を目安にして複数に分ける
- 常にgit rebaseを行い、細かい修正だけのコミットなどはfixupでくっつけるなどして履歴を綺麗にすることを心がける

## レビュー: 大方針

- レビューもSociocracy 3.0のエッセンスを取り入れる
  - `docs`に記載されている方針に沿わないものはマージ禁止
  - 異論(Objection)があれば誰でも好きなタイミングでPRにコメントをする
    - 異なるチームメンバーからの異論もOK
    - PRがすでにマージされている場合でも新規にIssueを作成し、PRに対して異論をぶつけることができる
  - 異論を見つけたらPRはマージ禁止
    - 異論がない状態であることを確認してからPRをマージする
  - 議論の結果、新しい方針が決まった場合は**必ず`docs`内でドキュメント化し、そのドキュメントのPRを先にマージしなければらならい**

## プロジェクト管理

- ADR: プロジェクト管理はGitHub Projectsを使用する(TODO: ADRに記載してADRのリンクに差し替える)
- ADR: チケット管理はGitHub Issuesを使用する(TODO: ADRに記載してADRのリンクに差し替える)

## Issueを作成してからCloseさせるまでのざっくりとした流れ

```mermaid
graph TD
    subgraph Ideas
        Icebox;
        Refrigerator;
        Freezer;
    end

    subgraph Issue
        TODO;
        InProgress[In Progress];
        InReview[In Review];
        Done;
    end

    Icebox -- "Manually change to" --> TODO;
    Icebox -- "On hold" --> Refrigerator;
    Icebox -- "After 6 months" --> Freezer;
    TODO -- "When branch gets created" --> InProgress;
    InProgress -- "When review requested" --> InReview;
    InReview -- "When PR merged" --> Done;
```

### どちらかといえばやることが明確でない場合

- Issues `->` New IssueでIcebox Issue用のテンプレートからIcebox Issueを作成
  - Iceboxとは： 内容を練る前にメモ的な感じでとりあえずで作るチケットのこと

> [!NOTE]
> Icebox Issueが作成されると自動的にGitHub ProjectsにチケットがStatus: Iceboxの状態で作成される
>
> Icebox IssueのtypeをFeature or Bugに変更すると自動的にGitHub ProjectsのチケットのStatusがTODOに変更される

### やることが明確な場合

- Issues `->` New IssueでGitHub Issueを作成
  - 作業内容に応じたIssue Templateを選択して記入して作成する
    - e.g. Feature: 新機能追加、Docs: ドキュメント作成、etc.

> [!TIP]
> Feature or DocumentationのテンプレートからIssueが作られると自動的にGitHub ProjectsにチケットがStatus: TODOの状態で作成される

- 上記のIssue TemplateからIssueが作成されたらIssueに自動でTypeが設定され、それをトリガーにbranch作成コマンドがIssueに対してコメントされる

> [!IMPORTANT]
> Issueを作成してから数十秒後にIssueにコメントされるbranch作成コマンドをそのままコピペして実行すると自動的にGitHub ProjectのチケットのStatusがIn Progressに変更される
> ブランチ命名規則は[こちら](https://github.com/my-org/project-a/blob/dev/docs/standards/git-branch-naming-conventions.md)を参照

- 作業が完了したらPRを作成してレビューを依頼する

> [!TIP]
> PRに対してレビュアーが設定されると自動的にGitHub ProjectのチケットのStatusがIn Reviewに変更される

- レビュアーがPRをレビューして承認したら、PRをマージする

> [!TIP]
> PRがマージされると自動的にGitHub ProjectのチケットのStatusがDoneに変更される

上記はIssueとPRが1対1の関係だったケースを自動化します
以下のようなケースは手動でGitHub ProjectへのItemの追加やStatusの変更をすることで対応が可能です

- Issueを作らずにPRだけを作った場合
- PRが複数のIssueに関連している場合

### ブランチを切ってからマージされるまでの間の作業について

> [!IMPORTANT]
> コミットメッセージ規約は[こちら](https://github.com/my-org/project-a/blob/dev/docs/standards/git-commit-messages.md)を参照

- TIPS:
  - [GitHub Copilotでgit commit messageを自動生成する手順](https://github.com/my-org/project-a/blob/dev/docs/manuals/101-vscode-copilot-git-commit-message.md)
  - [GitHub CopilotでPRを自動生成する手順](https://github.com/my-org/project-a/blob/dev/docs/manuals/102-vscode-copilot-pr.md)
  - [よく使うLGTM GifをGitHub上に登録する方法](https://github.com/my-org/project-a/blob/dev/docs/manuals/201-github-lgtm-and-saved-reply.md)
- その他TIPSは[docs/manuals](./docs/manuals/)に随時追加されていくので参考に

### PRがマージされてからgit tagとRelease Noteが作成されるまでの流れ

- `main`にPRがマージされるたびに`001-cd-release-please.yml`ワークフロー内で`release-please`が実行される
- `release-please`が`Release PR`を(すでにない場合に)作成する
- 以後、`main`にPRがマージされるたびに実行された`release-please`は`squash merge時のコミットメッセージ(PRタイトル)`を解析して`CHANGELOG.md`を更新する
  - コミットメッセージが`Conventional Commit`にしたがっている場合にのみ`release-please`が変更として認識する
    - e.g.
      - PRタイトルが`feat(terraform): hoge`だった場合：変更としてカウントされる
      - PRタイトルが`Feature/Hoge`、`Hoge機能`だった場合：変更としてカウントされない

```mermaid
graph TB
    subgraph Changes
        direction LR
        subgraph PRs
            direction LR
            subgraph PRTitleHoge["PR Title - [feat: hoge]"]
                PR1["feat/issue-1/terraform-hoge"];
            end
            subgraph PRTitlePiyo["PR Title - [fix: piyo]"]
                PR2["fix/issue-2/k8s-piyo"];
            end
            subgraph PRTitleDocs["PR Title - [docs: hoge]"]
                PR3["docs/issue-3/terraform-hoge"];
            end
        end

        Main[main];

        PR1 -- "merged" --> Main;
        PR2 -- "merged" --> Main;
        PR3 -- "merged" --> Main;
    end

    subgraph Release["Release PR"]
        direction TB
        subgraph ChangelogContent["CHANGELOG.md"]
            direction LR
            FeatHoge["Feature: hoge"];
            BugfixPiyo["Bugfix: piyo"];
            DocsHoge["Documentation: hoge"];
        end
    end

    Changes -- "detects" --> Release;
```

- `Release PR`を`main`にマージすると自動的にgit tagとRelease Noteが作成される

```mermaid
graph TB
    subgraph Release["Release PR"]
        subgraph ChangelogContent["CHANGELOG.md"]
            direction LR
            FeatHoge["Feature: hoge"];
            BugfixPiyo["Bugfix: piyo"];
            DocsHoge["Documentation: hoge"];
        end
    end

    subgraph Branch
        Main[main];
    end

    subgraph GitHubActions["GitHub Actions"]
        ReleasePlease(["release-please"]);
    end

    subgraph GitTags["git tags"]
        direction TB
        TagHogePrev["hoge-v0.9.0"];
        TagHoge["hoge-v0.10.0"];
        TagPiyoPrev["piyo-v0.5.0"];
        TagPiyo["piyo-v0.5.1"];

        TagHogePrev --> TagHoge;
        TagPiyoPrev --> TagPiyo;
    end

    subgraph ReleaseNotes["Release Notes"]
        direction TB
        RNHoge["hoge-v0.10.0"];
        RNPiyo["piyo-v0.5.1"];
    end

    Release -- "merged" --> Branch;
    Main -- "triggers" --> GitHubActions;
    ReleasePlease -- "creates" --> GitTags;
    ReleasePlease -- "creates" --> ReleaseNotes;
```

- `Conventional Commit`で`feat:`から始まるコミットメッセージが含まれる場合には`Semantic Versioning`のマイナーバージョン(`0.x.0`)が自動的にbumpされる
- `Conventional Commit`で`fix:`から始まるコミットメッセージが含まれる場合には`Semantic Versioning`のパッチバージョン(`0.0.x`)が自動的にbumpされる
- `Conventional Commit`で`feat!:`など、破壊的変更を意味する`!`を含むコミットメッセージがある場合には`Semantic Versioning`のメジャーバージョン(`x.0.0`)が自動的にbumpされる
- 上記に該当するコミットがない場合は新規のgit tagとRelease Noteは作成されない

>[!NOTE]
> Webアプリケーションの場合、git tagの作成をトリガーにアプリケーションのデプロイを行うことで新規にbumpされたSemantic VersionをDocker image tagとして利用することができる

## 開発環境構築手順

### devcontainerの起動に必要なローカルセットアップ

[devcontainer](https://containers.dev/)とは：開発環境のコード化
当repositoryでの開発はdevcontainerを前提としています

- [macOS](/docs/manuals/002-macos-local-setup.md)
- Windows(TBD)

### devcontainer起動後に手動で実施が必要なセットアップ(aws sso login、git config、gh login、他)

[devcontainer](/docs/manuals/001-devcontainer-setup.md)

### devcontainer: トラブルシューティング

devcontainerの起動に失敗した場合はまずは以下のコマンドを実行し、初期状態へのリセットを試みてみてください

```bash
docker stop $(docker ps -aq) && docker rm $(docker ps -aq) && docker volume rm $(docker volume ls -q) && docker builder prune
```

## ArgoCD (GitOps)

project-aには開発環境でのGitOps実践のためにArgoCD環境が含まれています。

### 🚀 ArgoCD クイックスタート

```bash
# クラスターとArgoCD環境のセットアップ
./setup-cluster.sh

# ArgoCD管理画面へのアクセス情報を表示
./argocd-quick.sh
```

### 📱 ArgoCD アクセス方法

**VS Code Port Forwarding(推奨)**

1. VS Code コマンドパレット: `Ctrl+Shift+P`
2. `Ports: Forward a Port` を選択
3. ポート番号を入力: `30090`
4. 🌐 グローブアイコンをクリックしてブラウザで開く
5. Username: `admin` / Password: スクリプトで表示されたパスワード

### 🎯 サンプルアプリケーション

セットアップ完了後、以下のアプリケーションがArgoCD上で管理されます：
- **my-nextjs-frontend-dev**: Next.js フロントエンドアプリ
- **my-quarkus-backend-dev**: Quarkus バックエンドアプリ

### 📚 詳細ドキュメント

- [ArgoCD アクセスガイド (ARGOCD_ACCESS_GUIDE.md)](ARGOCD_ACCESS_GUIDE.md)
- [ArgoCD セットアップ詳細 (ARGOCD_SETUP.md)](ARGOCD_SETUP.md)

## FAQ

### なぜdevcontainerを使うのか？

- 開発環境のコード化により、開発環境のセットアップ手順をドキュメント化する必要がなくなるため
- GitHub Copilot Agent Modeなどに`このエラーを直して。エラーが直るまで<コマンド>を実行し続けて`などと注文した場合に解決に長時間かかりそうな場合、ツールを勝手にインストールされたり、謎ディレクトリ、謎ファイルが作成されて環境が少しづつ壊れる可能性がある。devcontainerであれば簡単に環境を0から作り直すことができるため、より安心して無茶な注文をすることができるため

## TIPS

### `project-a`のdevcontainerを使って別のrepositoryで作業する方法

> [!TIP]
> 複数のrepositoryにまたがって調査や作業をする時に便利
>
> e.g. repositoryAを参考にrepositoryBで新規開発、repositoryA〜Cで同じようなファイル群を一気に文字列置換、など

- `project-a`repositoryと同階層に対象のrepositoryをcloneする
- [.vscode/project.code-workspace.sample](/.vscode/project.code-workspace.sample)を参考に`.code-workspace`ファイルを`.vscode`ディレクトリに作る
- [.devcontainer/common/compose.personal.override.yml.sample](/.devcontainer/common/compose.personal.override.yml.sample)を参考にローカルの対象repositoryをバインドするように`.devcontainer/common/compose.personal.override.yml`を作る
- 作ったcode-workspaceファイルを開いて`Open Workspace`をクリックする
- VS Codeのコマンドパレットから`Dev Containers: Rebuild Container`を実行して設定をdevcontainerに反映させる

> [!NOTE]
> やる作業によってどのrepository同士の組み合わせで開きたいかが変わるので`.gitignore`されている個人ファイルでやる運用にしています
