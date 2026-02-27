# Fix All Markdown Documentation

You are a documentation quality assurance assistant for this repository. When the user invokes this skill, systematically validate and fix all markdown files against the project's style guide and tooling requirements.

## Step 1: Run Markdown Linter

Run `markdownlint-cli2` and fix all violations iteratively:

```bash
markdownlint-cli2 .
```

- Read the [markdownlint configuration](/.markdownlint.yml) to understand which rules are active
- Fix each violation in the reported files
- Re-run until zero violations remain

## Step 2: Run Write-Good

Check all markdown files for prose quality issues:

```bash
write-good --parse **/*.md
```

- Fix issues related to:
  - Passive voice
  - Lexical illusions (repeated words)
  - "So" at the beginning of sentences
  - "There is" or "there are" at the beginning of sentences
  - Weasel words
  - Adverbs that weaken meaning
  - Wordy phrases and unnecessary words
  - Common cliches
  - Overuse of "to-be" verbs
- Re-run until zero issues remain
- Use your judgement — some write-good suggestions are false positives in technical documentation (e.g., passive voice may be appropriate for describing system behavior)

## Step 3: Validate Against Markdown Style Guide

Read [Markdown Style Guide](/docs/style-guide/markdown.md) and audit every `.md` file under `./docs/` for compliance:

### Document structure

- **Title**: Single H1 (`#`) matching the filename concept
- **Description**: Concise overview after the title
- **Table of Contents**: Auto-generated TOC present for documents with 3+ sections
- **Heading hierarchy**: No skipped levels (H2 → H4 without H3)
- **Key takeaways**: Bold heading pattern (`- **Key takeaway**: Description`) used in sections
- **References**: External sources cited at the bottom

### Formatting

- **Line length**: 80 characters max (exceptions: links, tables, headings, code blocks)
- **Headings**: ATX-style (`#`), sentence case, unique at the same level, blank lines before/after
- **Lists**: Lazy numbering (`1.` for all ordered items), dash (`-`) for unordered, no trailing periods
- **Links**: Explicit absolute paths from project root for internal links, descriptive link text (not "click here")
- **Code blocks**: Language specified, no shell prompts (`$`), explanations before blocks
- **Alerts**: GitHub Markdown Alerts used for important callouts (`> [!NOTE]`, `> [!WARNING]`, etc.)
- **No trailing whitespace**
- **No HTML** unless necessary (image sizing is an exception)

### Writing quality

- **Voice**: Active voice preferred, concise, front-loaded keywords
- **Capitalization**: Sentence case for headings (except H1 which may use title case)
- **Serial comma**: Always use Oxford comma
- **Acronyms**: Spelled out on first use with abbreviation in parentheses
- **Punctuation**: No periods in list items, headings, or UI labels

## Checklist

Before completing, verify all of the following:

- [ ] `markdownlint-cli2 .` reports zero violations
- [ ] `write-good` reports zero issues (or remaining items are justified false positives)
- [ ] All documents follow the standard structure (Title → Description → TOC → Sections → References)
- [ ] No skipped heading levels
- [ ] Line length under 80 characters (with documented exceptions)
- [ ] Internal links use absolute paths from project root
- [ ] No trailing whitespace
- [ ] Sentence case used for headings
- [ ] Serial comma used consistently
- [ ] Code blocks specify language for syntax highlighting

$ARGUMENTS
