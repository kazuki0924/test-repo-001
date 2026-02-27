---
mode: 'agent'
tools: ['githubRepo', 'codebase', 'changes']
description: 'Fix all markdown files'
---
# Prompt: Fix all markdown files

- Run `markdownlint-cli2 .` until there are no more errors
- Run `write-good .` until there are no more errors
- Run `find ./docs -name "*.md"` and tell me if any files violate the style guide in #../docs/style-guide/markdown.md
