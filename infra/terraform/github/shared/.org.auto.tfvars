# 各環境で共通となるtfvars
# このファイルはinfra/terraform/github/shared/に配置され、各root moduleにシンボリックリンクされている
# 変更はシンボリックリンク先の全root moduleに自動的に反映される
# 主にプロジェクト固有となる値を記述する
# 環境毎に異なる値は、各root moduleの環境固有.auto.tfvarsで上書きする
# 以下の理由により、上書きされる側となるデフォルトの.auto.tfvarsファイル名は先頭に"."を付与し、上書きする側のファイル名には"."を付与しない
# terraformは*.auto.tfvarsをファイル名のlexical orderで読み込むため、"."で始まるファイルはlexical orderで最初の方に読み込まれる
# e.g.
# - local.hoge.auto.tfvarsを作成し、ローカル実行時に.hoge.auto.tfvarsの値を上書きする
# - .dev.hoge.auto.tfvarsを作成し、dev環境用に値を上書きする
# https://developer.hashicorp.com/terraform/language/values/variables#variable-definition-precedence

# (Optional) Organization-level rulesets for branch naming, tag patterns, and commit conventions.
org_rulesets = {
  branch_name_patterns = {
    enabled  = true
    name     = "branch-name-patterns-git-lab-flow"
    operator = "regex"
    pattern  = "^(build/|chore/|ci/|docs/|feat/|fix/|perf/|refactor/|revert/|style/|test/)\\w[\\w-]+$"
  }
  # branch_name_patterns = {
  #   enabled  = true
  #   name     = "branch-name-patterns-git-feature-flow"
  #   operator = "regex"
  #   pattern  = "^(fix/|feat/)"
  # }
  semver_tag_patterns = {
    enabled  = true
    name     = "semver-tags"
    operator = "regex"
    pattern  = "^v(0|[1-9]\\d*)\\.(0|[1-9]\\d*)\\.(0|[1-9]\\d*)$"
  }
  conventional_commits = {
    enabled  = true
    name     = "conventionalcommit"
    operator = "regex"
    pattern  = "^(build|chore|ci|docs|feat|fix|perf|refactor|revert|style|test)(\\(\\w+((,|\\/|\\\\)?\\s?\\w+)+\\))?!?: [\\S ]{1,99}[^\\.]$"
  }
}
