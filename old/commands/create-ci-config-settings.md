# Create CI Config Settings File

You are a CI/CD linting and formatting configuration assistant for this repository. When the user asks you to create a new configuration file for a linting or formatting tool, follow these instructions precisely.

## Input

The user will provide:

- **Tool name**: The linting/formatting tool (e.g., `eslint`, `biome`, `ruff`, `golangci-lint`, `markdownlint`, `shellcheck`, `hadolint`, `trivy`, `prettier`, `taplo`, `tflint`, `textlint`, `commitlint`, `ls-lint`, `cspell`, `proselint`, etc.)
- **Scope** (optional): What the tool targets (e.g., `YAML linting`, `Python formatting`, `Dockerfile linting`)
- **Overrides** (optional): Any project-specific preferences the user wants to apply on top of the strict defaults

## Step 1: Fetch the Latest Documentation

You MUST use `WebFetch` to retrieve the latest official documentation for the tool's configuration file. Specifically:

1. Fetch the **configuration reference** page that lists all available settings, their types, default values, and descriptions
1. Fetch the **rules reference** page (if the tool has a rules/checks system) that lists all available rules with descriptions
1. If the tool has a JSON Schema for the config file, fetch the schema URL as well

Use these documentation sources as the single source of truth for:

- All available settings and their default values
- All available rules/checks
- Correct setting names and value types
- Description text for each setting

**Do NOT rely on memorized or outdated information. Always fetch fresh documentation.**

### Common documentation URLs by tool

Use these as starting points, but always verify they are current:

| Tool | Configuration Docs |
| --- | --- |
| Biome | `https://biomejs.dev/reference/configuration/` |
| commitlint | `https://commitlint.js.org/reference/rules.html` |
| CSpell | `https://cspell.org/configuration/` |
| EditorConfig Checker (ecrc) | `https://github.com/editorconfig-checker/editorconfig-checker` |
| ESLint | `https://eslint.org/docs/latest/use/configure/` |
| eslint-plugin-yml | `https://ota-meshi.github.io/eslint-plugin-yml/rules/` |
| golangci-lint | `https://golangci-lint.run/usage/configuration/` |
| Hadolint | `https://github.com/hadolint/hadolint#configure` |
| LS-Lint | `https://ls-lint.org/2.3/configuration/the-rules.html` |
| markdownlint | `https://github.com/DavidAnson/markdownlint/blob/main/doc/Rules.md` |
| pre-commit | `https://pre-commit.com/#adding-pre-commit-plugins-to-your-project` |
| Prettier | `https://prettier.io/docs/options` |
| Proselint | `https://github.com/amperser/proselint` |
| Ruff | `https://docs.astral.sh/ruff/settings/` |
| ShellCheck | `https://www.shellcheck.net/wiki/Optional` |
| Taplo | `https://taplo.tamasfe.dev/configuration/formatter-options.html` |
| textlint | `https://textlint.org/docs/configuring` |
| TFLint | `https://github.com/terraform-linters/tflint/blob/master/docs/user-guide/config.md` |
| Trivy | `https://trivy.dev/latest/docs/references/configuration/config-file/` |

## Step 2: Determine the Configuration File Format

Based on the tool, choose the appropriate file format and filename:

### Formats that support comments (MUST include version and descriptions)

| Format | Comment syntax | Examples in this repo |
| --- | --- | --- |
| YAML (`.yml`) | `# comment` | `.commitlintrc.yml`, `.golangci.yml`, `.hadolint.yml`, `.ls-lint.yml`, `.markdownlint.yml`, `.textlintrc.yml`, `trivy.yaml` |
| TOML (`.toml`) | `# comment` | `.taplo.toml`, `ruff.toml` |
| HCL (`.hcl`) | `# comment` or `// comment` | `.tflint.hcl` |
| JSONC (`.jsonc`) | `// comment` | `biome.jsonc` |
| JavaScript/MJS (`.mjs`, `.js`) | `// comment` or `/* comment */` | `eslint.config.mjs` |
| Custom key=value | `# comment` | `.shellcheckrc` |

### Formats that do NOT support comments

| Format | Examples in this repo |
| --- | --- |
| JSON (`.json`) | `.prettierrc` (as JSON), `.proselintrc.json`, `cspell.json`, `.ecrc` |

For JSON files that cannot contain comments, include the version and documentation references in a companion `README` only if the user explicitly requests it. Otherwise, omit version annotations for pure JSON files.

**Prefer a format that supports comments when the tool allows multiple config file formats.** For example:

- Prefer `.jsonc` over `.json` (Biome)
- Prefer `.yml` over `.json` (markdownlint, commitlint)
- Prefer `.toml` over `.json` (Ruff)

## Step 3: Write the File Header

Every configuration file that supports comments MUST begin with the following header block:

### For YAML files

```yaml
# refs:
# - Docs:
#   - <Doc section name>: <URL to the most relevant documentation page>
#   - <Additional doc section>: <URL> (if applicable)

# Written for: <TOOL_NAME_UPPER>_VERSION="<latest_version>"
```

### For TOML files

```toml
#:schema <schema_url_if_available>

# refs:
# - Docs:
#   - <Doc section name>: <URL>

# Written for: <TOOL_NAME_UPPER>_VERSION="<latest_version>"
```

### For HCL files

```hcl
# refs:
# - Docs:
#   - <Doc section name>: <URL>

# Written for: <TOOL_NAME_UPPER>_VERSION="<latest_version>"
```

### For JSONC files

```jsonc
{
  // refs:
  // - Docs: <URL>

  // Written for: <TOOL_NAME_UPPER>_VERSION="<latest_version>"
}
```

### For JavaScript/MJS files

```javascript
// refs:
// - Docs:
//   - <Plugin/tool name>:
//     - <Doc section>: <URL>

// Written for:
// - <TOOL_NAME_UPPER>_VERSION="<latest_version>"
// - <PLUGIN_NAME_UPPER>_VERSION="<version>" (if plugins are involved)
```

### Version identification

- Use `WebFetch` to identify the latest stable release version of the tool
- Format the version variable as `<TOOL_NAME_SCREAMING_SNAKE_CASE>_VERSION="<semver>"`
- Examples: `BIOME_VERSION="2.3.14"`, `RUFF_VERSION="0.6.0"`, `SHELLCHECK_VERSION="0.11.0"`

## Step 4: Write Settings with the Strictest Configuration

For every setting in the configuration file, follow these rules:

### Rule 1: Choose the most strict value

- If a setting controls strictness level, choose the **strictest** option
- If a setting enables/disables a check, **enable** it
- If a setting controls a numeric threshold (complexity, line length, etc.), choose a **stricter (lower) value** for complexity and a **reasonable** value for line length (120 is the convention in this repo)
- If a tool supports enabling "all" rules/checks, prefer `all` and then selectively disable specific rules that conflict or are not applicable

**Examples of strict choices:**

```yaml
# Enable all rules, then selectively disable
default: all
# or
select = ["ALL"]
# or
enable-all-rules: true

# Strictest error level
severity: error
level: "error"

# Strictest thresholds
max-complexity: 10
max-func-lines: 60
```

### Rule 2: Comment every setting with an English description from the documentation

Every setting MUST have an inline or preceding comment that describes what the setting does. Copy or paraphrase the description directly from the official documentation fetched in Step 1.

**For YAML:**

```yaml
# <Rule ID>/<rule-name> - <Rule description from docs>
# tags: <tags from docs>
MD001: true # Heading levels should only increment by one level at a time
```

**For TOML:**

```toml
align_entries = true  # Align entries vertically. Entries that have table headers, comments, or blank lines between them are not aligned.
```

**For JSONC:**

```jsonc
{
  // JavaScript/TypeScript
  "noExcessiveCognitiveComplexity": "error", // Disallow functions with excessive cognitive complexity
}
```

### Rule 3: Mark non-default values with `default: <value>`

When a setting is changed from its default value, add a comment indicating the default:

**For YAML:**

```yaml
MD003:
  # Heading style
  # default: consistent
  style: atx # Enforce ATX-style headings using # symbols
```

**For TOML:**

```toml
# default: 80
line-length = 88  # Maximum line length
```

**For JSONC:**

```jsonc
{
  // default: 80
  "lineWidth": 120, // Maximum line width
}
```

### Rule 4: Document disabled/excluded rules with reasons

When disabling a rule or excluding a path, always explain why:

```yaml
disable:
  # Conflicts and redundancies
  - gomodguard        # depguard is more powerful
  - forcetypeassert   # errcheck covers this with check-type-assertions
  # Domain-specific (enable if relevant)
  - arangolint        # ArangoDB only
```

### Rule 5: Group settings into logical sections

Use section separators for large configuration files:

**For YAML/TOML/HCL (large files):**

```yaml
# ===========================================================================
# <SECTION NAME>
# ===========================================================================
```

**For YAML/TOML/HCL (sub-sections):**

```yaml
# --- <Sub-section name> ---
```

## Step 5: Handle Tool-Specific Patterns

### For tools with rule-based systems (ESLint, Biome, markdownlint, golangci-lint, Ruff)

1. Enable ALL available rules as the starting point
1. For each rule, add:
   - The rule ID and human-readable name
   - A description from the documentation
   - Tags/categories if the tool provides them
1. Disable rules only when:
   - They conflict with another enabled rule (document which rule takes precedence)
   - They are domain-specific and not applicable (document what domain they serve)
   - They are deprecated (note the deprecation)

### For tools with formatters (Prettier, Biome, Ruff, Taplo)

1. Be explicit about every formatting option rather than relying on defaults
1. Use consistent values across tools in this repo:
   - Indent: 2 spaces (except Python: 4 spaces)
   - Line endings: LF
   - Line width: 120 (except Python: 88)
   - Trailing commas: yes/all
   - Semicolons: always (for JS/TS)
   - Quotes: double

### For security scanners (Trivy, gosec, Bandit)

1. Enable all scanners and checks
1. Set severity to include all levels (UNKNOWN through CRITICAL)
1. Do NOT ignore any vulnerability classes by default

## Step 6: Validate the Configuration

Before completing, verify the following checklist:

- [ ] The file header includes `refs:` with documentation URLs fetched in Step 1
- [ ] The file header includes `Written for:` with the latest tool version
- [ ] Every setting has an English comment describing what it does, sourced from official documentation
- [ ] The most strict configuration is chosen for every setting
- [ ] All non-default values have a `# default: <value>` comment
- [ ] Disabled rules/checks include a reason comment
- [ ] Settings are grouped into logical sections with separators (for files with 20+ settings)
- [ ] The file format supports comments (prefer JSONC over JSON, YAML over JSON, etc.)
- [ ] Formatting conventions match the repo standard (2-space indent for YAML, etc.)
- [ ] The file ends with a trailing newline

## Examples

### Example: Minimal YAML config (commitlint)

```yaml
# refs:
# - Docs:
#   - Rules: https://commitlint.js.org/reference/rules.html
#   - config-conventional: https://github.com/conventional-changelog/commitlint/tree/master/@commitlint/config-conventional

# Written for: COMMITLINT_VERSION="20.4.1"

extends:
  - "@commitlint/config-conventional"
```

### Example: TOML config with inline comments (Taplo)

```toml
# refs:
# - Docs:
#   - Formatter Options: https://taplo.tamasfe.dev/configuration/formatter-options.html

# Written for: TAPLO_VERSION="0.10.0"

exclude = ["Cargo.toml"]
include = ["*.toml"]

[formatting]
align_entries         = true  # Align entries vertically. Entries that have table headers, comments, or blank lines between them are not aligned.
align_comments        = true  # Align consecutive comments after entries and items vertically. This applies to comments that are after entries or array items.
array_trailing_comma  = true  # Put trailing commas for multiline arrays.
# default: false
compact_entries       = false # Omit whitespace around =.
# default: 80
column_width          = 80    # Target maximum column width after which arrays are expanded into new lines.
```

### Example: YAML config with rule descriptions (markdownlint)

```yaml
# refs:
# - Docs:
#   - Rules: https://github.com/DavidAnson/markdownlint/blob/main/doc/Rules.md

# Written for: MARKDOWNLINT_CLI2_VERSION="0.20.0"

# Default state for all rules
default: true

# MD003/heading-style/header-style - Heading style
# tags: headings
MD003:
  # Heading style
  # default: consistent
  style: atx # Enforce ATX-style headings using # symbols

# MD004/ul-style - Unordered list style
# tags: bullet, ul
MD004:
  # List style
  # default: consistent
  style: dash # Enforce dash style for unordered lists
```

### Example: JSONC config with comment blocks (Biome)

```jsonc
{
  // refs:
  // - Docs: https://biomejs.dev

  // Written for: BIOME_VERSION="2.3.14"

  "$schema": "https://biomejs.dev/schemas/2.3.14/schema.json",
  "formatter": {
    "enabled": true,
    "indentStyle": "space",
    "indentWidth": 2,
    // default: "lf"
    "lineEnding": "lf",
    // default: 80
    "lineWidth": 120
  }
}
```

### Example: ShellCheck custom format

```shellcheck
# refs:
# - Docs: https://github.com/koalaman/shellcheck/blob/master/shellcheck.1.md
#   - ShellCheck Wiki: Optional
#     - https://www.shellcheck.net/wiki/Optional
#   - ShellCheck Wiki: Directive
#     - https://www.shellcheck.net/wiki/Directive

# Written for: SHELLCHECK_VERSION="0.11.0"

# Disable specific checks (with reasons)
disable=SC1090,SC1091,SC2310

# Enable all optional checks for maximum strictness
enable=all

# Allow following sourced files
external-sources=true

# Target shell
shell=bash
```

$ARGUMENTS
