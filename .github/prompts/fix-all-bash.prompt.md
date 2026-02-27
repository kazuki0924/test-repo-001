---
mode: 'agent'
tools: ['githubRepo', 'codebase', 'changes']
description: 'Fix all bash scripts'
---
# Prompt: Fix all bash scripts

- Run `make bats` until there are no more errors
- Run `make kcov`, then run `cat ./tests/scripts/bash/coverage.json` and show me the coverage
- Run `find ./scripts -name "*.sh"` and tell me if any files violate the style guide in #../docs/style-guide/bash.md
- Run `find ./tests -name "*.bats"` and tell me if any files violate the style guide in #../docs/style-guide/bats.md
