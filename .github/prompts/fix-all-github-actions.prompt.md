---
mode: 'agent'
tools: ['githubRepo', 'codebase', 'changes']
description: 'Fix all github actions'
---
# Prompt: Fix all github actions

- Run `find ./.github/workflows -name "*.yml"` and tell me if any files violate the style guide in #../docs/style-guide/github-actions.md
