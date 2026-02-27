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

# GitHub Copilotでgit commit messageを自動生成する手順

## はじめに

本ドキュメントではGitHub Copilotを使ってgit commit messageを自動生成する手順を説明します

## 背景 / 目的

- `release-please`を使って正しくリリースノートを自動生成するためには、すべてのgit commit messageがConventional Commits v1.0.0に従った形式で書かれている必要があります
- Conventional Commits v1.0.0に従った形式で書く負担を減らすため、GitHub Copilotを使ってgit commit messageを自動生成して作業フローを自動化する試みです

## 前提条件

- 開発環境構築手順にしたがってVS Code Insidersを使ってdevcontainerでこのrepositoryを開いていること

## コミットメッセージ作成手順

### Source Controlサイドバーを開いてGenerate Commit Message with Copilotをクリックする

<img src="/docs/images/101-vscode-copilot-git-commit-message-001.png" alt="Source Control Sidebar" width="50%">

<img src="/docs/images/101-vscode-copilot-git-commit-message-002.png" alt="Generate Commit Message with Copilot" width="50%">

## 補足

- `.vscode/settings.json`でCopilotに`.github/.copilot-commit-message-instructions.md`を参照するように指示しています
- 一度の変更が多すぎるとCopilotが指示を無視することが多いので1 commitのファイル数を少なくすることを推奨します
