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

# GitHub CopilotでPRを自動生成する手順

## はじめに

本ドキュメントではGitHub Copilotを使ってPRを自動生成する手順を説明します

## 背景 / 目的

- GitHubでPRを作成/編集する方法は主に以下の方法があります。
  - GitHub Web UIからPRを作成
  - VS CodeのGitHub Pull Requests拡張機能からPRを作成
  - gh cliでPRを作成
- ReviewerとRevieweeの双方にとってもっとも労力的にwin-winとなるPRの作成方法を模索する試み

## 前提条件

- 開発環境構築手順にしたがってVS Code Insidersを使ってdevcontainerでこのrepositoryを開いていること

## PR作成手順

### GitHub Pull Requestsサイドバーを開いてCreate Pull Requestをクリックする

> [!IMPORTANT]
> devcontainerでこのrepositoryを開いていれば自動的にGitHub Pull Requests拡張がインストールされます

<img src="/docs/images/102-vscode-copilot-pr-001.png" alt="GitHub Pull Requests Sidebar" width="50%">

### Generate with Copilotをクリックする

<img src="/docs/images/102-vscode-copilot-pr-002.png" alt="Create Pull Request" width="50%">
<img src="/docs/images/102-vscode-copilot-pr-003.png" alt="Generate with Copilot" width="50%">

- CreateでPRが作成されます。

### (任意) さらにGitHub Web UIでSummaryを生成する

- 作成されたPRをWebで開き、Editをクリックします

<img src="/docs/images/102-vscode-copilot-pr-004.png" alt="Generate with Copilot" width="50%">

- Copilot actions→Generate Summaryをクリックします

<img src="/docs/images/102-vscode-copilot-pr-005.png" alt="Generate with Copilot" width="50%">
<img src="/docs/images/102-vscode-copilot-pr-006.png" alt="Generate with Copilot" width="50%">
<img src="/docs/images/102-vscode-copilot-pr-007.png" alt="Generate with Copilot" width="50%">
- さらに詳細なサマリーが追加されます。

### (任意) さらにGeminiなどで日本語に翻訳する

- 複雑な内容のPRの場合、日本語に翻訳することを推奨

## 補足

- `.vscode/settings.json`でCopilotに`.github/.copilot-pr-instructions.md`を参照するように指示しています
- 変更が多すぎるとCopilotが指示を無視することが多いので1 PRのファイル数を少なくすることを推奨します
