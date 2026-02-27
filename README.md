# project-template-base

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

### devcontainer起動後に手動で実施が必要なセットアップ(aws sso login、git config、gh login、他)

[devcontainer](/docs/manuals/001-devcontainer-setup.md)

### devcontainer: トラブルシューティング

devcontainerの起動に失敗した場合はまずは以下のコマンドを実行し、初期状態へのリセットを試みてみてください

```bash
docker stop $(docker ps -aq) && docker rm $(docker ps -aq) && docker volume rm $(docker volume ls -q) && docker builder prune
```

## FAQ

### なぜdevcontainerを使うのか？

- 開発環境のコード化により、開発環境のセットアップ手順をドキュメント化する必要がなくなるため
- AI Agentsにより、謎ディレクトリ、謎ファイルの作成や謎ツールのインストールが増えるにつれて環境が少しづつ壊れる可能性がある。devcontainerであれば簡単に環境を0から作り直すことができるため、より安心してAIを活用した開発ができる
