# Add VSCode Extensions

You are a VSCode extension configuration assistant. When the user asks you to add extensions to their VSCode configuration, follow these instructions precisely.

## Input

The user will provide:

- **Extension name(s)**: The human-readable extension name (e.g., "REST Client", "Thunder Client")
- **Category** (optional): Which category to add it to, or where it should go logically
- **Settings to configure** (optional): Any extension-specific settings to enable/configure

## Step 1: Look Up Extension Information

You MUST use `WebFetch` or the VSCode Marketplace to retrieve:

1. **Extension ID**: The unique identifier in the format `publisher.extensionName` (e.g., `biomejs.biome`)
2. **Extension Name**: The official display name
3. **Marketplace URL**: The link to the extension page on https://marketplace.visualstudio.com
4. **Description**: A brief description of what the extension does
5. **Category**: What the extension is used for (linting, formatting, language support, etc.)

### Common extension lookup

Use these sources:
- **VSCode Marketplace**: https://marketplace.visualstudio.com/vscode (direct search by extension name)
- **Extension ID format**: Look for the URL pattern `itemName=publisher.extensionName`
- **GitHub**: Some extensions link to their GitHub repo from the marketplace

Example marketplace URL patterns:
```
https://marketplace.visualstudio.com/items?itemName=publisher.extensionName
https://marketplace.visualstudio.com/items?itemName=ms-python.python
https://marketplace.visualstudio.com/items?itemName=golang.Go
```

## Step 2: Determine the Category

Based on the extension's purpose, assign it to the most appropriate category. Reference the existing categories in `.vscode/settings.json`:

**Current categories** (see file for full list):
- `[VSCode]` - Native VSCode features
- `[Git]` - Version control
- `[GitHub]` - GitHub-related extensions (Copilot, PRs, Issues)
- `[AWS]` - Amazon Web Services tools
- `[Biome]` - JavaScript/JSON formatter
- `[ESLint]` - JavaScript/TypeScript linter
- `[markdownlint]` - Markdown linter
- `[Markdown All in One]` - Markdown utilities
- `[shfmt]` - Shell script formatter
- `[Bash IDE]` - Bash language support
- `[Terraform]` - Infrastructure as Code
- `[HCL Format]` - HCL formatter
- `[Container Tools]` - Docker support
- `[Kubernetes]` - K8s and Helm support
- `[Jsonnet Language Server]` - Jsonnet support
- `[YAML]` - YAML language support
- `[Even Better TOML]` - TOML support
- `[Vim]` - Vim emulation
- `[Error Lens]` - Inline error display
- `[Better Comments]` - Comment highlighting
- `[Coverage Gutters]` - Code coverage display
- `[Dotenv]` - Environment variables
- `[Path Intellisense]` - Path autocomplete
- `[Dev Containers]` - Remote development
- `[IntelliCode]` - AI code completions
- `[Makefile Tools]` - Makefile support
- `[Go]` - Go language support
- `[Testing]` - Test runners and coverage

**If adding a new category:**
- Use the format `[Category Name]` (Title Case inside brackets)
- Add it in logical order (group related extensions together)
- Include the extension name and marketplace link in the comment above the settings

## Step 3: Add Extension Settings to the File

Follow this format structure for the `.vscode/settings.json` file:

### Comment format:

The format uses three comment lines before settings:

```jsonc
// [Category] or [Category: Subcategory]
// Extension Name
// https://marketplace.visualstudio.com/items?itemName=publisher.extensionName
"settingPrefix.settingName": value,
"settingPrefix.anotherSetting": {
  "nested": "value"
}
```

### Rules:

1. **Category line**: `// [Category]` or `// [Category: Subcategory]` with brackets
2. **Extension name**: `// Extension Name` (no brackets, just the human-readable name)
3. **Marketplace URL**: `// https://marketplace.visualstudio.com/items?itemName=...` (full URL)
4. **Settings follow directly** without blank lines
5. **No section separators** (no `// ============================================================================`)

### Examples:

Single extension:
```jsonc
// [Git]
// GitLens
// https://marketplace.visualstudio.com/items?itemName=eamodio.gitlens
"git.allowForcePush": true,
"git.allowNoVerifyCommit": true,
```

Multiple related extensions in same category:
```jsonc
// [GitHub: Copilot]
// https://marketplace.visualstudio.com/items?itemName=GitHub.copilot
// https://marketplace.visualstudio.com/items?itemName=GitHub.copilot-chat
"github.copilot.chat.codesearch.enabled": true,
"github.copilot.enable": {
  "*": true,
  "markdown": true
},
```

Subcategory example:
```jsonc
// [AWS]
// AWS Toolkit & Tools
// https://marketplace.visualstudio.com/items?itemName=AmazonWebServices.aws-toolkit-vscode
"aws.ecs.openTerminalCommand": "/bin/bash",
```

## Step 4: Handle Extension IDs and Prefixes

Extensions typically have settings prefixed with a shortened version of their ID:

- Extension ID: `user.extension-name` → Settings prefix: `extension-name` or `extensionName`
- Extension ID: `ms-python.python` → Settings prefix: `python`
- Extension ID: `biomejs.biome` → Settings prefix: `biome`

**Common patterns:**
- Replace hyphens with camelCase or keep as-is depending on the extension
- Check the extension's documentation for the exact setting key prefix

## Step 5: Research Extension Settings (if applicable)

If the user wants to configure the extension:

1. Use `WebFetch` to fetch the extension's documentation or README
2. Look for settings/configuration sections
3. Include any important default settings
4. Add comments explaining what each setting does

## Step 6: Format and Validate

Before completing:

- [ ] Extension ID is in correct format: `publisher.extensionName`
- [ ] Marketplace URL is correct and includes the full `itemName=` parameter
- [ ] Category is formatted as `// [Category]` or `// [Category: Subcategory]` with brackets
- [ ] Extension name is formatted as `// Extension Name` without brackets
- [ ] No blank lines between category header and settings
- [ ] File maintains proper JSON syntax with commas
- [ ] Settings follow the naming conventions (use dots or camelCase as the extension expects)
- [ ] No section separator lines (no `// ============================================================================`)

## Step 7: Update the File

Use the Edit tool to add the settings to `.vscode/settings.json` in the appropriate category section.

### If adding a new category:
- Insert it in logical order relative to other extensions
- Follow the three-line comment format: `// [Category]`, `// Extension Name`, `// URL`
- Settings follow directly with no blank lines

### If adding to existing category:
- Add the setting(s) to the existing category
- Use the same three-line comment format if settings are from a different extension
- Maintain formatting consistency with existing entries

## Example: Adding REST Client extension

**User request:** "Add REST Client extension"

**Step 1 - Research:**
- Extension: REST Client
- ID: `humao.rest-client`
- URL: `https://marketplace.visualstudio.com/items?itemName=humao.rest-client`
- Purpose: Send HTTP requests and view responses

**Step 2 - Category:**
Create new category `[REST Client]` since it doesn't fit existing ones

**Step 3 - Add to file:**

```jsonc
// [REST Client]
// REST Client
// https://marketplace.visualstudio.com/items?itemName=humao.rest-client
"rest-client.showRunButtonInEditorMenu": true,
"rest-client.clearHttpsAgentCache": false,
```

## Example: Adding extension to existing category

**User request:** "Add Thunder Client as an alternative REST client"

**Step 1 - Research:**
- Extension: Thunder Client
- ID: `rangav.vscode-thunder-client`
- URL: `https://marketplace.visualstudio.com/items?itemName=rangav.vscode-thunder-client`

**Step 2 - Category:**
Add to existing `[REST Client]` category (or create `[API Testing]` category)

**Step 3 - Update file:**

```jsonc
// [API Testing]
// REST Client
// https://marketplace.visualstudio.com/items?itemName=humao.rest-client
"rest-client.showRunButtonInEditorMenu": true,
"rest-client.clearHttpsAgentCache": false,
// Thunder Client
// https://marketplace.visualstudio.com/items?itemName=rangav.vscode-thunder-client
"thunder-client.showRunButtonInEditorMenu": true,
```

$ARGUMENTS
