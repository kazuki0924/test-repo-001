// refs:
// - Docs:
//   - eslint-plugin-yml:
//     - Rules: https://ota-meshi.github.io/eslint-plugin-yml/rules/

// Written for:
// - ESLINT_VERSION="10.0.0"
// - ESLINT_PLUGIN_YML_VERSION="3.1.2"

import js from "@eslint/js";
import eslintPluginYml from "eslint-plugin-yml";

export const eslintConfig = [
  js.configs.recommended,
  ...eslintPluginYml.configs.standard,
  {
    rules: {
      // enforce consistent line breaks after : indicator
      "yml/block-mapping-colon-indicator-newline": ["error", "never"], // :後の改行禁止
      // enforce consistent line breaks after ? indicator
      "yml/block-mapping-question-indicator-newline": ["error", "never"], // ?後の改行禁止
      // require or disallow block style mappings.
      "yml/block-mapping": [
        "error",
        {
          // {}禁止
          singleline: "always",
          multiline: "always",
        },
      ],
      // enforce consistent line breaks after - indicator
      "yml/block-sequence-hyphen-indicator-newline": ["error", "never"], // -後の改行禁止
      // require or disallow block style sequences.
      "yml/block-sequence": [
        "error",
        {
          // []禁止
          singleline: "always",
          multiline: "always",
        },
      ],
      // enforce YAML file extension
      "yml/file-extension": ["warn", { extension: "yml", caseSensitive: true }], // .yaml禁止(.yml統一)
      // enforce consistent indentation
      "yml/indent": [
        // インデント: 2スペース
        "error",
        2,
        {
          indentBlockSequences: true,
          indicatorValueIndent: 2,
        },
      ],
      // enforce naming convention to key names
      "yml/key-name-casing": [
        "error",
        {
          camelCase: true,
          // camelCase, SCREAMING_SNAKE_CASE, kebab-case, snake_caseを許可
          // biome-ignore lint/style/useNamingConvention: required to use as key
          PascalCase: false,
          // biome-ignore lint/style/useNamingConvention: required to use as key
          SCREAMING_SNAKE_CASE: true,
          "kebab-case": true,
          // biome-ignore lint/style/useNamingConvention: required to use as key
          snake_case: true,
          ignores: [],
        },
      ],
      // disallow empty document
      "yml/no-empty-document": ["error"], // 空document禁止
      // disallow empty mapping keys
      "yml/no-empty-key": ["error"], // 空mapping key禁止
      // disallow empty mapping values
      "yml/no-empty-mapping-value": ["error"], // 空mapping value禁止
      // disallow empty sequence entries
      "yml/no-empty-sequence-entry": ["error"], // 空sequence entry禁止
      // disallow tabs for indentation.
      "yml/no-tab-indent": ["error"], // tab indent禁止
      // disallow trailing zeros for floats
      "yml/no-trailing-zeros": ["error"], // 浮動小数点数の末尾の0禁止
      // require or disallow plain style scalar.
      "yml/plain-scalar": ["error", "always"], // plain style scalar必須
      // enforce the consistent use of either double, or single quotes
      "yml/quotes": [
        "error",
        {
          // ''禁止(""統一)
          prefer: "double",
          avoidEscape: true,
        },
      ],
      // disallow mapping keys other than strings
      "yml/require-string-key": ["error"], // 文字列以外のmapping key禁止
      // require mapping keys to be sorted
      // あえてソートしたくない事が多々あるため無効化
      // "yml/sort-keys": ["error", {}], // マッピングキーのソート
      // require sequence values to be sorted
      // あえてソートしたくない事が多々あるため無効化
      // "yml/sort-sequence-values": ["error", {}], // シーケンス値のソート
      // disallow parsing errors in Vue custom blocks
      "yml/vue-custom-block/no-parsing-error": ["error"], // Vue custom blockのparse error無効化
      // {}禁止なので無効化
      // enforce consistent line breaks inside braces
      // "yml/flow-mapping-curly-newline": ["error", "never"], // flow mappingの{}内での改行禁止
      // enforce consistent spacing inside braces
      // "yml/flow-mapping-curly-spacing": ["error", "always"], // flow mappingの{}内のスペースは一貫していなければならない
      // []禁止なので無効化
      // enforce linebreaks after opening and before closing flow sequence brackets
      // "yml/flow-sequence-bracket-newline": ["error", "consistent"], // flow sequenceの[]での改行は一貫してなければならない
      // enforce consistent spacing inside flow sequence brackets
      // "yml/flow-sequence-bracket-spacing": ["error", "always"], // flow sequenceの[]内のスペース必須
      // enforce consistent spacing between keys and values in mapping pairs
      "yml/key-spacing": [
        "error",
        {
          // :の前後のスペース: 前はなし、後はあり
          beforeColon: false,
          afterColon: true,
          mode: "strict",
        },
      ],
      // disallow irregular whitespace
      "yml/no-irregular-whitespace": ["error"], // イレギュラーな空白文字禁止
      // disallow multiple empty lines
      "yml/no-multiple-empty-lines": ["error", { max: 1 }], // 連続する空行は最大1行まで
      // enforce consistent spacing after the `#` in a comment
      "yml/spaced-comment": [
        "error",
        // コメント記号#の後のスペース必須
        "always",
        {
          exceptions: [],
          markers: [],
        },
      ],
    },
  },
  {
    ignores: ["pnpm-lock.yaml", "tests/scripts/bash/k8s/fixtures/helm/**/*.yml"],
  },
];
