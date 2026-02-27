---
applyTo: "**/*.sh"
---
# Instructions: bash

- Follow [Bash Style Guide](/docs/style-guide/bash.md)
- Write in the same style as [projects_update_status.sh](/scripts/bash/github/workflows/projects_update_status.sh)
- Run `shellcheck <path-to-bash-file>` to check the bash files before finishing up
- Always use bash parameter expansion over sed, etc.
- Always wrap variables with "{}" including "${1}", "${2}", "${@}" etc.
- Do not create temporary files in your script
- Make sure to source the shared functions in the same style as the following:

```bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/log.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/validations.sh"
```

- In the functions, exit 1 on error instead of using `return 1`
- Using `return 0` is not necessary in functions, as the last command's exit status is returned by default
