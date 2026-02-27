<!--
refs:
- 日本語ドキュメントの構成の参考にしたもの：
  - Future Enterprise Arch Guidelines: Markdown設計ドキュメント規約
    - https://future-architect.github.io/arch-guidelines/documents/forMarkdown/markdown_design_document.html
  - Future Enterprise Arch Guidelines: Gitブランチフロー規約
    - https://future-architect.github.io/arch-guidelines/documents/forGitBranch/git_branch_standards.html
  - Future Enterprise Arch Guidelines: コードレビューガイドライン
    - https://future-architect.github.io/arch-guidelines/documents/forCodeReview/code_review.html
  - Future Enterprise Arch Guidelines: Slack利用ガイドライン
    - https://future-architect.github.io/arch-guidelines/documents/forSlack/slack_usage_guidelines.html
-->

# devcontainer Setup

## はじめに

本ドキュメントではdevcontainer起動後に手動で実施が必要なセットアップを説明します。

## git

.gitignoreが設定されていなければ設定する

```bash
git config --global user.name "Your Name"
git config --global user.email "your.email@example.com"
```

## aws cli

aws cliで作業する場合は以下のコマンドでブラウザを介したログインを行ってください。

> **Note**: AWS SSO start URLにはデュアルスタックURL(`*.app.aws`、IPv4/IPv6両対応)を
> 使用しています。URLは`.env`の`AWS_SSO_START_URL`に記載されています。

### project Sandbox(project-sandbox)へのログイン

`.env`に`export AWS_DEFAULT_PROFILE="project-sandbox"`と設定されているのでそのままだとデフォルトでproject Sandboxにログインする

```bash
aws sso login
```

### project Inc(project-main)へのログイン

```bash
export AWS_PROFILE="project-main" && aws sso login
```

## gh

ghを使ったGitHubの操作をする場合は以下のコマンドでブラウザを介したログインを行ってください。

``` bash
gh auth login
```

- 以下のように回答する
  - What account do you want to log into? `GitHub.com`
  - What is your preferred protocol for git operations on this host? `SSH`
  - Upload your SSH public key to your GitHub account?
    - SSH public keyが作成されていない場合：
      - Generate a new SSH key to add to your GitHub account? (Y/n) `Y`
      - 以降はoptionalなのでお好みで設定
    - GitHub用にすでに作成してある場合はそれを選択する
  - How would you like to authenticate GitHub CLI? `Login with a web browser`
    - 以降はプロンプトの指示に従う
