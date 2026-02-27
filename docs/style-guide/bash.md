# bash Style Guide

This guide outlines the style, standards, best practices, tips and tricks for writing bash scripts in this project.

> [!NOTE]
> The following style decisions are mainly targeting scripts with medium to large complexity and are not necessarily applicable to scripts that are small and simple.
> Consider the decisions made in existing scripts in the codebase and use your best judgement when applying them to new scripts.

- [bash Style Guide](#bash-style-guide)
  - [General structure](#general-structure)
  - [Naming conventions](#naming-conventions)
  - [Bash versions](#bash-versions)
  - [Permissions](#permissions)
  - [Tools](#tools)
  - [Formatting](#formatting)
  - [Path](#path)
  - [ERR trap](#err-trap)
  - [Logging](#logging)
  - [Error handling](#error-handling)
  - [Comments](#comments)
  - [Temporary files/directories](#temporary-filesdirectories)
  - [Arrays](#arrays)
  - [Quoting](#quoting)
  - [Array expansions](#array-expansions)
  - [Output redirection](#output-redirection)
  - [Conditionals](#conditionals)
  - [Functions](#functions)
    - [Shared functions](#shared-functions)
    - [`usage()` function](#usage-function)
    - [`parse_args()` function](#parse_args-function)
  - [Parameter expansions](#parameter-expansions)
  - [Defensive programming](#defensive-programming)
  - [Subshells vs. command grouping](#subshells-vs-command-grouping)
  - [Performance considerations](#performance-considerations)
  - [Best practices](#best-practices)
  - [References](#references)

## General structure

Each bash script should follow this general structure:

```bash
#!/usr/bin/env bash
# Use the environment's bash interpreter for portability.

# --- Description ---
# [Description of the script's purpose and functionality]
# ---
# [日本語でのスクリプトの用途、目的の説明]

# --- Unofficial bash strict mode ---
# -E: Enable ERR trap inheritance in functions, command substitutions, and subshells.
# -e: Exit when a command exits with a non-zero status.
# -u: Treat unset variables and parameters as an error and exit.
# -o pipefail: Causes a pipeline to return the exit status of the last command in the pipe that failed.
set -Eeuo pipefail

# --- Default shell options ---
# Treat failed globs as errors rather than expanding to the literal pattern.
shopt -s failglob
# Allow globs that match nothing to expand to nothing (empty string).
shopt -s nullglob
# Inherit error trapping to maintain errexit behavior in subshells and command substitutions
# inherit_errexit requires Bash 4.4+; skip on older versions (e.g. most macOS default is Bash 3.2)
if [[ ${BASH_VERSINFO[0]:-0} -gt 4 || (${BASH_VERSINFO[0]:-0} -eq 4 && ${BASH_VERSINFO[1]:-0} -ge 4) ]]; then
	shopt -s inherit_errexit
fi

# --- Default globals ---
# Removed " " from Internal Field Separator by default
IFS=$'\n\t'

# ---
# Environment variables required:
# ---
# Example E2E testing commands:

# --- Source shared functions ---

function_a() {
  # Function implementation
}

function_b() {
  # Function implementation
}

main() {
  # Usecase function to execute all the functions
}

# Execute main function when shell runs script directly (not sourced)
# coverage-ignore-begin
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main
fi
# coverage-ignore-end
```

- **shbang**: Use `#!/usr/bin/env bash` to use the environment's bash interpreter instead of hardcoding the path to bash. This makes the script more portable across different systems
- **Description**: Provide a brief description of the script's purpose and functionality
  - Replace the comment with a usage function if the script accepts arguments
  - Document required and optional environment variables if applicable
  - Provide example commands for E2E testing
- **Unofficial bash strict mode**: This mode enforces strict error detection and prevents subtle bugs
- **Default shell options**: Set shell options to control behavior, such as treating failed globs as errors and allowing empty globs
- **Default globals**: Set the common global variables, such as the Internal Field Separator (IFS), etc.
- **Source shared functions**: Source any shared functions or libraries that the script depends on
- **Functions**: Define functions that encapsulate the script's logic
  - Each function should have a clear purpose. Use a descriptive name
- **Main function**: Define a `main` function that serves as the entry point for the script
  - This function should call other functions in the appropriate order to achieve the script's purpose
  - Call the `main` function when executing the script directly (not when sourcing it)

## Naming conventions

- **Directory structure**:
  - Organize all bash scripts in the following directory structure unless otherwise specified:

  ``` bash
  scripts/
  ├── bash/
  │   ├── <category_a>/
  |   |   └── <scope>_script_1.sh
  |   |   └── ...
  │   ├── <category_b>/
  |   |   └── <scope>_script_2.sh
  |   |   └── ...
  │   ├── ...
  │   └── lib/
  │       ├── shared_functions_a.sh
  │       ├── shared_functions_b.sh
  │       └── ...
  ```

  - Use `snake_case` for all directories
  - Group scripts by category, sub-category, scopes, etc. to improve organization and readability
  - Use a `lib` directory for shared functions and libraries.
  - Extract query languages, etc. to their own directory and import them as static files to allow CI to check them with formatters, linters, and security check tools, etc.
    - e.g. `graphql`, `sql`, `nrql`, etc.
- **Filenames**:
  - Use `snake_case` for all filenames
  - Use the `.sh` extension for all bash script files
  - Should be in the format of `<scope>_<categories(optional)>..._<name>.sh`
  - e.g., `issues_do_something.sh`, `pr_do_something.sh`
- **Variables**: Use `lower_snake_case` for global modifiable variables and variables in functions defined with `local` or `declare -r`
  - e.g., `my_variable`, `loop_count`
- **Constants**: Use `UPPER_SNAKE_CASE` for environment variables and global constants declared with `readonly`
  - e.g., `MAX_RETRIES`, `DEFAULT_TIMEOUT`
- **Functions**:
  - Use `lower_snake_case` for function names
    - e.g., `process_file`, `check_status`
  - Use `category::function_name` for shared functions
    - e.g., `log::info`, `validations::check_required_vars`

## Bash versions

Use the latest release of bash to get the newest features, improvements and bug fixes.

## Permissions

- **Executables**: Set executable permissions with `chmod 0755 script.sh` as needed
- **Non-executables**: Use `chmod 0644` for non-executable files(e.g., `lib/*.sh`)

## Tools

- **CI**: Use the following tools for CI checks:
  - **Linter**: [shellcheck](https://github.com/koalaman/shellcheck) - Check for syntax errors, style issues, and potential bugs in shell scripts
  - **Formatter**: [shfmt](https://github.com/mvdan/sh) - Format shell scripts to a consistent style
    - Define the format in `.editorconfig`
  - **Unit test**: [bats](https://github.com/bats-core/bats-core) - A testing framework for bash scripts
  - **Code coverage**: [kcov](https://github.com/SimonKagstrom/kcov) - Code coverage tool for bash scripts
    - There should be links to coverage reports in the README.md via badges
- **local**: Use [pre-commit](https://github.com/pre-commit/pre-commit) to run these tools locally before committing changes
  - `shellcheck`
  - `shfmt`
- **Checks**: Do not merge PR with bash scripts that:
  - Fails any of the above checks
  - Doesn't have bats tests
  - Coverage is below the percentage threshold defined in the CI workflow
  - Has no documentation

## Formatting

> [!WARNING]
> kcov stops working if you split lines inside command substitutions, so if that happens, ignore this rule and keep the command substitution on a single line

- **shfmt**: Ensure consistent formatting across all scripts with `shfmt` and it's configuration defined in the `.editorconfig` file
- **shellcheck**: Ensure further consistency using some of the optional rules that are configurable with  `shellcheck`(e.g. `SC2250` Prefer putting braces around variable references even when not strictly required)
- **Rules not covered by shfmt or shellcheck**: Follow these rules that `shfmt` or `shellcheck` does not enforce:
  - **Double quotes**: Always use double quotes around variables(including when capturing command substitutions results to variables) to prevent word splitting and globbing issues

  ```bash
  # Bad
  echo $my_variable

  # Good
  echo "${my_variable}"
  other_variable="$(command --with-args)"
  ```

  - **Pipelines**: Break long pipelines onto lines for readability, indenting each command

  ```bash
  # Bad
  grep 'pattern' input.txt | sed "s/foo/bar/g" | sort | uniq > output.txt

  # Good
  grep 'pattern' input.txt |
    sed "s/foo/bar/g" |
    sort |
    uniq > output.txt

  # Exceptions
  result="$(grep 'pattern' input.txt | sed "s/foo/bar/g" | sort | uniq)"
  ```

  - **Functions**:
    - Don't use `function` keyword
    - Use K&R style for function braces (opening brace on the same line as the function definition).

    ```bash
    # Bad
    function my_function() {
      echo "Hello"
    }

    # Good
    my_function() {
      echo "Hello"
    }
    ```

## Path

Handle paths by following these guidelines:

- **Relative paths**: Use `$(dirname "${BASH_SOURCE[0]}")` to reference the script's directory
- **Absolute paths**: Use `$(realpath "${BASH_SOURCE[0]}")` to get the absolute path of the script

```bash
source "$(dirname "${BASH_SOURCE[0]}")/../../lib/log.sh"
```

## ERR trap

Source the `./scripts/bash/lib/log.sh` file to activate the following:

1. **Error trap**: Use the `ERR` trap to catch errors
1. **Stack traces**: Include line numbers and file information in the `ERR` trap
1. **Log exit codes**: Log the exit code of the last command that failed in the `ERR` trap

## Logging

Source the `./scripts/bash/lib/log.sh` file and use the shared functions to achieve the following:

- **Log levels**: Log messages at different levels for better traceability
  - `log::info`: For informational messages to log to `stdout`
  - `log::warn`: For warnings to log to `stderr`
  - `log::error`: For error messages to log to `stderr`
  - `log::debug`: For debug messages (optional) to log to `stderr`
- **Pretty print JSON**: Use the `log::debug::beautify_json` to pretty print JSON data for better readability while in development
- **Debug mode**: The script can optionally add Debug mode where verbose messages prints when `DEBUG_MODE=true`

```bash
# If Debug mode
if [[ -n "${DEBUG_MODE:-false}" ]]; then
  log::debug "Hoge: ${hoge}"
fi
```

## Error handling

- **Function calls**: When calling the functions in the main function, let `set -e` and `ERR` trap handle errors
- **When to handle errors**: If we're calling a command that we expect to fail, we should handle the errors within the function
  - Use `if !some_command; then; do_something; exit 1; fi` pattern for error handling instead of `some_command || { do_something; exit 1 }` for consistency

```bash
# Bad
some_command || {
  log::error "Error: some_command failed" >&2
  exit 1
}

# Good
if ! some_command; then
  log::error "Error: some_command failed" >&2
  exit 1
fi
```

## Comments

- **Explain**: Use comments to explain complex logic or important decisions. Explain *why* and not *what*(the code should show what it does)
- **Warn**: Shell scripts are notorious for unexpected behavior. Use comments to warn about potential pitfalls or important considerations
- **Don't repeat**: Avoid repeating what the code does in comments. Instead, explain why you wrote the code this way
- **Avoid over-commenting**: Don't comment on every line. Try and keep the balance between clarity and verbosity
- **Organize**: Organize comments into sections for better readability. Use `# ---` for separating sections

## Temporary files/directories

- **See if there's other ways**: Avoid creating temporary files or directories unless necessary
- **Use `mktemp`**: If you must create a temporary files or directories, use `mktemp` to create a unique temporary file or directory
- **`trap` cleanup**: If you use mktemp, use `trap` to clean up temporary files or directories when the script exits

```bash
# Create a temporary file
temp_file="$(mktemp)"

# Clean up the temporary file
trap 'rm -f "${temp_file}"' EXIT

# Create a temporary directory
temp_dir="$(mktemp -d)"

# Clean up the temporary directory
trap 'rm -rf "${temp_dir}"' EXIT
```

## Arrays

- **Command output to array**: Use `mapfile -t` to read the output of a command or a file that are `newline-delimited string` into an array
- **Function returning array**: When returning more than one values in a function, return them as a `newline-delimited string` so that the caller can use `mapfile -t` to read them into an array in the same way as above

```bash
mapfile -t my_array <<<"$(my_function "arg1" "arg2")"
```

## Quoting

Generally, use quotes to prevent word splitting and globbing. Use the following table to determine when and how to quote:

| Quote Type | Variable Expansion | Command Substitution | Globbing | Word Splitting | Usage |
|------------|-------------------|----------------------|----------|---------------|-------|
| `""`       | Performed         | Performed            | Suppressed | Suppressed  | Default: Use when you need variable/command substitution but want to prevent word splitting/globbing |
| `''`       | Suppressed        | Suppressed           | Suppressed | Suppressed  | When you want to treat everything as literal text |
| None       | Performed         | Performed            | Performed  | Performed   | Rare: Use specifically when word splitting and globbing are intentionally needed (use with caution) |

## Array expansions

Use the following quoting rules for array expansions:

| Syntax | Behavior | Use Case |
|--------|----------|----------|
| `"${arr[@]}"` | Each element as separate word | Looping, passing to commands |
| `"${arr[*]}"` | All elements as one string (joined by IFS) | Creating a single string |
| `${arr[@]}` | Unquoted: splits each element by IFS | Avoid - can cause unexpected behavior |

## Output redirection

This table summarizes common ways to redirect standard output (stdout), standard error (stderr), and standard input (stdin) in Bash.

| Use Case | Command Example | Explanation |
| :- | :- | :- |
| Print to stdout | `echo "message"` | Sends the message to standard output (stdout). |
| Print to stderr | `echo "error message" >&2` | Sends the error message to standard error (stderr). |
| Suppress stdout | `command > /dev/null` | Sends standard output (file descriptor 1) to `/dev/null` (discarded). Stderr is still displayed. |
| Suppress stderr | `command 2> /dev/null` | Sends standard error (file descriptor 2) to `/dev/null`. Stdout is still displayed. |
| Suppress both stdout and stderr | `command &> /dev/null` | Redirects stdout to `/dev/null`, then redirects stderr to where stdout is going (which is `/dev/null`). |
| Redirect stdout to a file | `command > output.txt` | Overwrites `output.txt` with the stdout of `command`. If the file doesn't exist, it's created. |
| Append stdout to a file | `command >> output.txt` | Appends the stdout of `command` to `output.txt`. If the file doesn't exist, it's created. |
| Redirect stderr to a file | `command 2> error.log` | Overwrites `error.log` with the stderr of `command`. |
| Append stderr to a file | `command 2>> error.log` | Appends the stderr of `command` to `error.log`. |
| Redirect stdout and stderr to same file | `command &> all_output.txt` | Redirects stdout to `all_output.txt`, then redirects stderr to where stdout is going (the same file). |
| Append stdout and stderr to same file | `command &>> all_output.txt` | Appends stdout to `all_output.txt`, then appends stderr to where stdout is going (the same file). |
| Redirect stdout to one file, stderr to another | `command > out.txt 2> err.txt` | Sends stdout to `out.txt` and stderr to `err.txt`. |
| Pipe stdout to another command | `command1 \| command2` | Sends the stdout of `command1` to the stdin of `command2`. Stderr of `command1` is not piped. |
| Pipe stdout and stderr to another command | `command1 \|& command2` | Redirects stderr of `command1` to its stdout, then pipes the combined stream to `command2`. |
| Read from a file as stdin | `command < input.txt` | `command` reads its standard input from `input.txt`. |
| Here String (stdin from a string) | `command <<< "some input string"` | `command` reads "some input string" as its standard input. (Bash specific) |
| Here Document (multiline stdin) | `command << EOF` <br> `line1` <br> `line2` <br> `EOF` | `command` reads the lines between `<< EOF` and `EOF` as its standard input. `EOF` is a delimiter. |

- `command` represents any executable command or script.
- `/dev/null` is a special file that discards all data written to it.
- `>` overwrites a file if it exists, or creates it if it doesn't.
- `>>` appends to a file if it exists, or creates it if it doesn't.
- `1` is the file descriptor for standard output (stdout).
- `2` is the file descriptor for standard error (stderr).
- `0` is the file descriptor for standard input (stdin).
- `&>` and `&>>` are Bash-specific syntax for redirecting both stdout and stderr.
- `|` is the pipe operator that sends the output of one command to another command.
- `|&` is the Bash-specific syntax for piping both stdout and stderr to another command.

## Conditionals

- **Use `[[ ]]`**: Always use `[[ ]]` over `[ ]` or `test` for conditional expressions

  `[[ ]]` is a bash keyword that is safer and more capable than `[ ]`:

  - No word splitting or glob expansion on variables inside
  - Supports `=~` for regex matching
  - Supports `&&` and `||` logical operators inside the expression
  - Supports pattern matching with `==`

  ```bash
  # Bad
  if [ -z "${var}" ]; then
    echo "var is empty"
  fi

  # Bad
  if test -z "${var}"; then
    echo "var is empty"
  fi

  # Good
  if [[ -z "${var}" ]]; then
    echo "var is empty"
  fi
  ```

- **Existence checks with command output**: When checking whether a command produces non-empty output (e.g., checking if a cloud resource exists), use the `[[ -n $(...) ]]` pattern consistently

  ```bash
  # Bad - relies on command exit code, which may not reflect existence for all commands
  aws s3api head-bucket --bucket 'my-bucket' >/dev/null 2>&1 && echo true || echo false

  # Good - for commands that return output directly
  [[ -n $(aws iam list-open-id-connect-providers --query '...' --output text 2>/dev/null) ]] && echo true || echo false

  # Good - for commands that don't produce stdout on success, append '&& echo exists' to convert the exit code into output
  [[ -n $(aws s3api head-bucket --bucket 'my-bucket' 2>/dev/null && echo exists) ]] && echo true || echo false
  ```

## Functions

- **exit**: Use `exit` to end the script with a specific exit code when applicable
- **Scope**: Always use `local` for variables and `declare -r` for constants defined within functions unless you specifically need to make change to a global variable (which we should avoid to prevent side effects whenever it's possible)

```bash
my_function() {
  declare -r file_path="${1}"

  if [[ ! -f "${file_path}" ]]; then
    echo "Error: File not found: ${file_path}" >&2
    exit 1
  fi

  local line_count
  line_count="$(wc -l < "${file_path}")"
  echo "File '${file_path}' has ${line_count} lines"
}
```

- **Documentation** Document functions thoroughly using a format based on python docstring:

```bash
function_name() {
  # Brief description of what the function does
  # ---
  # Arguments:
  #   $1: Description of first argument
  #   $2: Description of second argument
  #   ...
  # ---
  # Returns:
  #   0 on success
  # ---
  # Errors:
  #   exit 1 if specific error occurs
  # ---
  # Examples:
  #   function_name "arg1" "arg2"

  # Function implementation
}
```

### Shared functions

- If you plan to reuse a function across scripts, place it in a shared functions file
- Add following code to the top of the shared functions file to avoid errors of redefining readonly variables when sourcing the more than once:

```bash
# --- Short-circuit evaluation ---
# check if the function is already defined
[[ $(type -t "log::marker" || :) == function ]] && return 0

log::marker() {
  return 0
}
```

### `usage()` function

If the bash script accepts command line arguments, add a `usage()` function to display help information. The usage function should follow this pattern:

```bash
usage() {
  # Displays the help message

  cat << EOF
Usage:
  $(basename "${0}") <command> [options]

Example usage:
  $(basename "${0}") command1 -a "arg-a"
  $(basename "${0}") command2 -a "arg-a" -b "arg-b"
  $(basename "${0}") command3 -a "arg-a" -b "arg-b" -c "arg-c"

Commands:
  command1   Command 1 description
  command2   Command 2 description
  command3   Command 3 description
  help       Show this help message

Options:
  -a, --arg-a ARG_A   Description of the first argument
  -b, --arg-b ARG_B   Description of the second argument
  -c, --arg-c ARG_C   Description of the third argument
  -h, --help          Show this help message and exit

Environment variables required:
  SOME_ENV:   Description of the required environment variable

Optional environment variables (alternative to options):
  ARG_A:   Description of the optional environment variable
  ARG_B:   Description of the optional environment variable
  ARG_C:   Description of the optional environment variable
EOF
}
```

- **Commands**: commands represent the primary actions the script can perform
- **Arguments(or Options)**: arguments (or options) control the behavior of these commands by providing details or parameters

### `parse_args()` function

If the bash script accepts command line arguments, add a `parse_args()` function to parse the command line arguments and set corresponding environment variables. The `parse_args()` function should follow this pattern:

```bash
parse_args() {
  # Parses command line arguments and sets corresponding environment variables
  # ---
  # Arguments
  # $@: All command line arguments
  # ---
  # Returns
  # Command to execute
  # 0 if showing the help message
  # ---
  # Errors
  # exit 1 if command is unknown
  # exit 1 if option is unknown
  # show usage and exit 1 if no arguments exist

  local command="${1}"
  shift || true

  # --- Command Parsing ---
  case "${command}" in
    command1 | command2 | command3)
      : # Valid command, continue
      ;;
    help | -h | --help)
      usage
      exit 0
      ;;
    *)
      log::error "Unknown command '${command}'"
      usage
      exit 1
      ;;
  esac

  # --- Option Parsing ---
  while [[ ${#} -gt 0 ]]; do
    case "${1}" in
      -a | --arg-a)
        ARG_A="${2}"
        shift 2
        ;;
      -b | --arg-b)
        ARG_B="${2}"
        shift 2
        ;;
      -c | --arg-c)
        ARG_C="${2}"
        shift 2
        ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        log::error "Unknown option '${1}'"
        usage
        exit 1
        ;;
    esac
  done

  # Return which command to run
  echo "${command}"
}
```

Use the `parse_args()` function to parse command line arguments and set corresponding environment variables in the `main()` function in the following way:

```bash
main() {
  # Show help if no arguments provided
  if [[ ${#} -eq 0 ]]; then
    log::error "No arguments provided"
    usage
    exit 1
  fi

  # Parse command line arguments
  declare -r command="$(parse_args "${@}")"

  # Execute the command
  case "${command}" in
    command1)
      function_a
      ;;
    command2)
      function_b
      ;;
    command3)
      function_c
      ;;
    *)
      log::error "Unknown command '${command}'"
      exit 1
      ;;
  esac
}
```

## Parameter expansions

Use parameter expansion to manipulate variables and strings in bash. This table summarizes common parameter expansions in Bash:

| Expansion | Syntax | Explanation |
| :- | :- | :- |
| Default value if unset or null | `${parameter:-word}` | If `parameter` is unset or null, substitutes `word`. Otherwise, substitutes the value of `parameter`. |
| Assign default value if unset or null | `${parameter:=word}` | If `parameter` is unset or null, assigns `word` to `parameter` and substitutes its value. |
| Error if unset or null | `${parameter:?word}` | If `parameter` is unset or null, writes `word` to stderr and exits the shell. Otherwise, substitutes the value of `parameter`. |
| Substitute alternative value if defined | `${parameter:+word}` | If `parameter` has a value and is not null, substitutes `word`. Otherwise, substitutes nothing. |
| Substring expansion | `${parameter:offset:length}` | Expands to up to `length` characters of `parameter` starting at `offset`. |
| Length of parameter | `${#parameter}` | Substitutes the length of `parameter` in characters. |
| Remove shortest match from start | `${parameter#word}` | Removes the shortest match of `word` from the start of `parameter`. |
| Remove longest match from start | `${parameter##word}` | Removes the longest match of `word` from the start of `parameter`. |
| Remove shortest match from end | `${parameter%word}` | Removes the shortest match of `word` from the end of `parameter`. |
| Remove longest match from end | `${parameter%%word}` | Removes the longest match of `word` from the end of `parameter`. |
| Replace first match | `${parameter/pattern/string}` | Replaces the first match of `pattern` in `parameter` with `string`. |
| Replace all matches | `${parameter//pattern/string}` | Replaces all matches of `pattern` in `parameter` with `string`. |
| Uppercase first character | `${parameter^}` | Converts the first character of `parameter` to uppercase. |
| Uppercase all characters | `${parameter^^}` | Converts all characters of `parameter` to uppercase. |
| Lowercase first character | `${parameter,}` | Converts the first character of `parameter` to lowercase. |
| Lowercase all characters | `${parameter,,}` | Converts all characters of `parameter` to lowercase. |

## Defensive programming

Write defensive code:

1. **Parameter expansion**: Use parameter expansion for safer variables: `${var:-}` instead of `${var}`
1. **Default values**: Provide defaults for optional parameters: `${var:-default}`
1. **`?` for unset variables**: Use `${var:?}` to exit if a variable remains unset

```bash
# Default value
local hoge="${1:-'default_value'}"

# Exit if variable is unset
local foo="${FOO:?}"
```

1. **Check for required environment variables**: Check for required environment variables at the beginning of the main function
1. **Check for required binaries**: Check for required binaries at the beginning of the main function

> [!NOTE]
> We've provided a common functions in the `lib/validations.sh` file for checking required variables and required binaries.
> Source it in your scripts and use them unless you have a specific reason to create your own.

## Subshells vs. command grouping

Understand the difference between subshells and command grouping as they are crucial for managing variable scope and process behavior in bash scripts.

- **Subshells** (parentheses): `( commands )`
  - Creates a new process (child shell)
  - Variables set inside are not visible to the parent shell
  - Directory changes with `cd` are not visible to the parent shell
  - Exit inside terminates the subshell without affecting the parent shell

- **Command grouping** (braces): `{ commands; }`
  - Runs in the current shell (not a new process)
  - Variables set inside are visible after the block
  - Directory changes with `cd` persist after the block
  - Exit inside will exit the entire script
  - Requires semicolon or newline before closing brace

  | Feature | Subshell `(...)` | Command Grouping `{...;}` |
  |---------|-----------------|--------------------------|
  | Process | New child process | Current shell process |
  | Performance | Higher overhead | Lower overhead |
  | Variable Scope | Local to subshell | Shared with current shell |
  | `cd` Effect | Doesn't affect parent shell | Affects current shell |
  | `exit` Effect | Terminates the subshell without affecting parent | Exits the entire script |

```bash
# Subshell example:
(
  local_var="Hello"
  cd /tmp || exit 1
  echo "Inside subshell: ${local_var}"
)
# Output: Inside subshell: Hello
# The variable local_var is not accessible here
echo "Outside subshell: ${local_var}" # This will be empty
# Output: Outside subshell:

# Command grouping example:
{
  local_var="Hello"
  cd /tmp || exit 1
  echo "Inside command group: ${local_var}"
}
# Output: Inside command group: Hello
# The variable local_var is accessible here
echo "Outside command group: ${local_var}" # This will be Hello
# Output: Outside command group: Hello
# The directory change is persistent
echo "Current directory: $(pwd)" # This will be /tmp
# Output: Current directory: /tmp

# Command grouping and output redirection example:
# The output redirects to output.log and error.log
{
  echo "Step 1"
  echo "Step 2"
  echo "Error" >&2
} > output.log 2> error.log
# The output.log will contain:
# Step 1
# Step 2
# The error.log will contain:
# Error
```

## Performance considerations

- Avoid external command calls in loops
- Use built-in bash features instead of external commands when possible
- Consider using arrays for complex data structures

## Best practices

1. **Consistency**: Follow the established patterns in the codebase
1. **Modularity**: Break code into small, reusable functions
1. **Comments**: Add descriptive comments for complex logic
1. **Readability**: Favor readability over brevity
1. **Documentation**: Document all functions, arguments, and return values
1. **Idempotency**: Make scripts idempotent when possible
1. **Testing**: Write bats tests for all scripts
1. **Coverage**: Aim for 100% test coverage. Ignore lines that are not relevant to the script's functionality
1. **Dependencies**: Reduce external dependencies and document required tools
1. **Failure handling**: Handle failures with clear, actionable error messages
1. **Logging**: Use the shared logging functions and log messages at appropriate levels
1. **Command-line arguments**: For scripts that take arguments, add usage functions to display help information
1. **Hardcoding**: Never hardcode anything in the script
1. **Portability**: Ensure scripts are portable across different environments and directories
1. **Versioning**: Pin versions for anything that has a chance of changing in the future
1. **Avoid temporary files**: Avoid creating temporary files unless necessary
1. **Start small**: Start with a small script and gradually add complexity

## References

- Google Bash Style Guide: <https://google.github.io/styleguide/shellguide.html>
- The Linux Documentation Project: Advanced Bash-Scripting Guide: <https://tldp.org/LDP/abs/html/>
- Unofficial Bash Strict Mode - Aaron Maxwell: <http://redsymbol.net/articles/unofficial-bash-strict-mode/>
- robin-a-meade/unofficial-bash-strict-mode.md: <https://gist.github.com/robin-a-meade/58d60124b88b60816e8349d1e3938615>
