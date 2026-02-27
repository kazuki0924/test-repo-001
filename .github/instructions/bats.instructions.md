---
applyTo: "**/*.bats"
---
# Instructions: bats

- Follow [BATS Style Guide](/docs/style-guide/bats.md)
- Write in the same style as [projects_update_status.bats](/tests/scripts/bash/github/workflows/projects_update_status.bats)
- Run `bats <path-to-bats-file>` to check the bash files before finishing up
- Always use bash parameter expansion over sed, etc.
- Always wrap variables with "{}" including "${1}", "${2}", "${@}" etc.
- Do not create temporary files in your script. Use fixtures instead.
- Do not mock functions in the tests unless it's a api request
  - e.g.:
    - do not mock sed, grep, etc. use the actual binary
