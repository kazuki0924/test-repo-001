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

# macOS setup

- [macOS setup](#macos-setup)
  - [はじめに](#はじめに)
    - [1. Install Homebrew](#1-install-homebrew)
    - [2. Install Desktop Apps](#2-install-desktop-apps)
    - [3. Setup Rancher Desktop](#3-setup-rancher-desktop)
    - [4. Setup VS Code Insiders](#4-setup-vs-code-insiders)
    - [5. Configure VS Code Insiders](#5-configure-vs-code-insiders)
    - [6. (Optional) Install fonts with Nerd Font](#6-optional-install-fonts-with-nerd-font)
    - [7. Setup freelens](#7-setup-freelens)

## はじめに

本ドキュメントではmacOSで当repositoryのdevcontainerを起動するまでに必要なローカル開発環境を構築する手順を説明します。

### 1. Install Homebrew

macOS用パッケージマネージャーである`Homebrew`をインストールします。

<https://brew.sh/>

### 2. Install Desktop Apps

開発用エディターとして`VS Code Insider`をインストールします。

``` bash
brew install visual-studio-code@insiders
```

Dockerクライアントとして`Rancher Desktop`をインストールします。

``` bash
brew install rancher
```

### 3. Setup Rancher Desktop

以下のように`Rancher Desktop`を設定してください。

- Preferences `->` Virtual Machine `->` Hardware: Memory、CPUsを高めに設定することを推奨
- Preferences `->` Virtual Machine `->` Volumes `->` Mount Type: パフォーマンス向上のため、virtiofsに設定することを推奨
- Preferences `->` Virtual Machine `->` Emulation `->` Virtual Machine Type: パフォーマンスが向上のため、VZに設定することを推奨
- Preferences `->` Virtual Machine `->` Emulation `->` VZ Option: Enable Rosetta supportを推奨
- Preferences `->` Container Engine `->` Container Engine: dockerd(moby)推奨

### 4. Setup VS Code Insiders

- このrepositoryを開くとRemote Development拡張をインストールするように促されるのでインストールしてください
- Remote Development拡張をインストールした状態でこのrepositoryを開くとDev Containerで開く選択肢が現れるので画面の指示にしたがって`Dev Containerで開く`を押してください
- 初回(キャッシュが効かない内)はDev Containerのビルドに5分〜15分ぐらいかかったりする点に留意してください

### 5. Configure VS Code Insiders

- 以下はVS Codeの設定のち、devcontainerでの自動化が出来ない部分であるため各自で設定する必要があります：
  - 以下、Settings Syncで設定の同期が可能な設定：
    - Sidebar/Secondary Sidebarの並べ替え
    - keybindingsの設定
      - `./.vscode/keybindings.json`に推奨のキーバインドが記載されているので必要に応じて以下に追加する
        - `${HOME}/Library/Application Support/Code - Insiders/User/keybindings.json`

### 6. (Optional) Install fonts with Nerd Font

任意で`Nerd Font`が含まれる開発者向けフォントをインストールしてください

``` bash
brew install --cask font-cascadia-code-nf
```

### 7. Setup freelens

k8sクライアントとして`freelens`をインストールします。

``` bash
brew install freelens
```
