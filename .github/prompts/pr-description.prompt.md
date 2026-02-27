---
mode: 'agent'
tools: ['githubRepo', 'codebase', 'changes']
description: 'Generate PR description'
---
# Prompt: Generate PR description

- Use the following PR templates to generate PR description:
  - #../PULL_REQUEST_TEMPLATE/04-docs-en.md
    - For changes made nothing but documentation files
  - #../PULL_REQUEST_TEMPLATE/02-general-en.md
    - Any other cases
- Use `git diff "$(git branch --show-current)" origin/dev` to check the difference between the current branch and the dev branch
