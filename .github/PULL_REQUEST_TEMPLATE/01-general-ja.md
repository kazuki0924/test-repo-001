<!-- 実装用PRテンプレート -->

# 概要

<!-- 実装の概要を記載してください。 -->

## 実装の目的

<!-- 実装の目的と範囲を説明してください。 -->

## 実装の詳細

<!-- 機能をどのように実装したかなどの詳細を記載してください。 -->

## レビューされる側チェックリスト

実装の品質を意識した確認を行なってください。

- [ ] すべてのCIチェックが通っている
- [ ] 実装に適切なテストを含めている
- [ ] 関連するドキュメントを更新した
- [ ] 変更が期待通りに動作することを検証した
- [ ] プロジェクトのスタイルガイドにしたがっている
- [ ] セキュリティへの影響を考慮した
- [ ] パフォーマンスへの影響を確認した
- [ ] 自分のコード変更の品質をあらためて目視でレビューした

## レビューする側チェックリスト

プロジェクトのメンテナンス性を意識したレビューを行なってください。

- [ ] 上記のチェックリストをすべて確認した
- [ ] PR本文の内容が適切であることを確認した
- [ ] CIのチェックが通っていたとしても、あらためてブランチ名が[ブランチ命名規則](https://github.com/my-org/project-a/blob/dev/docs/conventions/git-branch-naming.md)にしたがっていることを確認した
- [ ] コミットメッセージが[コミットメッセージ規約](https://github.com/my-org/project-a/blob/dev/docs/conventions/git-commit-message.md)にしたがっていることを確認した
- [ ] CIのチェックが通っていたとしても、あらためてPRタイトルが[ConventionalCommits](https://www.conventionalcommits.org/ja/v1.0.0/)形式であることを確認した
- [ ] PRタイトルとコミットメッセージの`<scope>`が[当repositoryにおける<大分類(scope)>まとめ](https://github.com/my-org/project-a/blob/dev/docs/conventions/git-commit-message.md#typescope-examples)と表記揺れがないことを確認した
  - [ ] 上記に新規の`<大分類(scope)>`を追加する必要があるかを検討した
- [ ] PRに`Development` Fieldが設定されていることを確認した
- [ ] 今回のレビューで上記の`レビューされる側チェックリスト`に追加すべき項目がないかを検討した
- [ ] このPRテンプレートを含む各種ドキュメントでPR作成者に伝わっていない、または伝わりづらかった部分などを感じた場合、改善を検討した

## テスト(自動・手動テストが必要な場合)

<!-- 変更をどのようにテストしたか説明してください。必要に応じて手動テストの手順も含めてください。 -->

## 備考

<!--
レビュアーが知るべき情報はありますか？
レビュアーに特に確認してほしい観点はありますか？
この機能実装に関する特別な考慮事項はありますか？
-->

---

> [!IMPORTANT]
>
> - [ブランチ命名規則](https://github.com/my-org/project-a/blob/dev/docs/conventions/git-branch-naming.md)は`<type>/issue-<issue-number>/<scope>-<description>`となっており、したがっていない場合はCIチェックが失敗します
>   - Issueを作成するとブランチ命名規則にしたがったブランチ名が自動的にIssueにコメントされます
> - PRのタイトルを`Update me`にして作成した場合、[204-utils-on-pr-create.yml](https://github.com/my-org/project-a/actions/workflows/204-utils-on-pr-create.yml)によってブランチ名を元にPRタイトルが以下の形式で自動的に更新されます。(作成時の1回のみの実行)
>   - `<type>(<scope>): <description>`
> - PRタイトルは[release-please](https://github.com/googleapis/release-please)によるリリースノート及び`git tag`の自動生成を正しく行うために[ConventionalCommits](https://www.conventionalcommits.org/ja/v1.0.0/)形式(英語)で統一されている必要があります
>   - 想定される例: `feat(terraform): add terraform network module`, `ci(terraform): add github action for terraform validation`
<!-- その他、IMPORTANTに追記することがある場合はここに記載してください -->

---

> [!NOTE]
>
> - 各Fieldについて：
>   - `Assignees`はPR作成時に自動的に設定されます(作成時の1回のみの実行)。
>   - `Labels`はPR更新時に自動的に設定されます。
>   - `Projects`、`Milestone`は何も設定しないでください。
>     - 当プロジェクトではチケット(GitHub Projects Item)管理を簡略化するため、PRをGitHub Projectの対象外としています(GitHub  ProjectにItemとして追加が可能なのはIssueとPRのみ。つまりIssueのみをGitHub Project Itemとして扱う)。
>   - `Development`の設定を必須とします
>     - Issueにブランチを紐付けた場合、PR作成時に自動的にこの`Development` Fieldに設定されます。
>     - 各PRはIssueと紐付けることでチケットの中の1作業として扱います(PR自体を1チケットとしては扱わない)。
<!-- その他、NOTEに追記することがある場合はここに記載してください -->

---

> [!TIP]
> コミットメッセージに`[skip ci]`を含めることで、CIの実行をスキップできます。
<!-- その他、TIPに追記することがある場合はここに記載してください -->

<!-- 以下のアラート群は記載例です。使う場合はコメントインしてください。
> [!WARNING]
> 注意事項など

> [!CAUTION]
> 絶対にやってはいけないことなど
-->
