# Secrets management with SOPS

This document explains how we manage secrets in this repository
using SOPS (Secrets OPerationS) with AWS KMS encryption.

- [Secrets management with SOPS](#secrets-management-with-sops)
  - [What is SOPS?](#what-is-sops)
  - [Prerequisites](#prerequisites)
  - [Secret files](#secret-files)
    - [File naming convention](#file-naming-convention)
    - [Sample files](#sample-files)
  - [Workflow](#workflow)
    - [Creating a new secret file](#creating-a-new-secret-file)
    - [Editing an existing secret file](#editing-an-existing-secret-file)
    - [Using secrets in Terraform](#using-secrets-in-terraform)
  - [Security guidelines](#security-guidelines)
  - [FAQ](#faq)
  - [References](#references)

## What is SOPS?

SOPS is a tool for encrypting and decrypting files that supports
multiple key management services. In this repository, SOPS
encrypts secret files using AWS KMS (Key Management Service),
which provides:

- **Envelope encryption**: SOPS generates a unique data key for
  each file, encrypted by the KMS master key
- **Selective encryption**: Only values are encrypted while keys
  remain in plaintext, making diffs readable in version control
- **Multi-region support**: KMS keys are replicated across
  regions for resilience
- **Access control through IAM**: Encryption and decryption
  permissions are managed through AWS IAM policies

## Prerequisites

Before working with secrets, you need:

- **AWS CLI**: Installed and configured
- **SOPS**: Installed (`brew install sops` or
  see [SOPS releases](https://github.com/getsops/sops/releases))
- **AWS account access**: You must be able to log in to the AWS
  account where the SOPS KMS module has been deployed (the
  platform account). The KMS key ARN is stored in `.env.sample`
  as `SOPS_KMS_ARN`
- **IAM permissions**: Your IAM user or role must have
  `kms:Encrypt` and `kms:Decrypt` permissions on the SOPS KMS
  key

## Secret files

### File naming convention

All secret files follow this naming pattern:

```text
secrets.<purpose>.sops.yml
```

The current secret files in this repository are:

| File | Purpose |
|------|---------|
| `secrets.sops.yml` | General secrets (GitHub App private key, IAM admin password) |
| `secrets.github-actions.sops.yml` | GitHub Actions repository-level secrets |
| `secrets.users.sops.yml` | AWS IAM Identity Center (SSO) user definitions |

> [!IMPORTANT]
> All `secrets.*.sops.yml` files are excluded from version
> control via `.gitignore`. Only the corresponding `.sample`
> files are committed.

### Sample files

Each secret file has a `.sample` counterpart that is committed
to the repository:

```text
secrets.<purpose>.sops.yml.sample
```

Sample files contain:

- A standardized header comment explaining the file's purpose
- Instructions for copying and encrypting the file
- A note that SOPS uses AWS KMS and requires account access
- Example values in the same structure as the real file

## Workflow

### Creating a new secret file

1. Copy the sample file:

   ```bash
   cp secrets.<purpose>.sops.yml.sample \
     secrets.<purpose>.sops.yml
   ```

1. Replace example values with real secrets

1. Encrypt the file with SOPS:

   ```bash
   sops --encrypt --in-place secrets.<purpose>.sops.yml
   ```

### Editing an existing secret file

Use `sops` to open the file in your default editor, which
decrypts it temporarily for editing:

```bash
sops secrets.<purpose>.sops.yml
```

SOPS re-encrypts the file automatically when you save and close
the editor.

### Using secrets in Terraform

Terragrunt reads SOPS-encrypted files using the
`parse_sops_yaml_to_json.sh` script, which decrypts a SOPS
YAML file and outputs JSON:

```hcl
locals {
  secrets = jsondecode(run_cmd(
    "--terragrunt-quiet",
    "bash",
    "-c",
    "'${get_repo_root()}/scripts/bash/terraform/parse_sops_yaml_to_json.sh' '${get_repo_root()}/secrets.<purpose>.sops.yml'"
  ))
}
```

The script returns `{}` if the file does not exist or decryption
fails, allowing Terraform plans to run even without the secret
file present.

## Security guidelines

- **Never commit decrypted secret files**: The `.gitignore` is
  configured to exclude all `secrets.*.sops.yml` files
- **Rotate secrets regularly**: Update secret values and
  re-encrypt with SOPS periodically
- **Use the sample files as templates**: Always start from the
  `.sample` file to ensure the correct structure
- **Limit KMS key access**: Only grant `kms:Decrypt` to users
  and roles that need access to secrets
- **Verify encryption before committing**: Run
  `sops --decrypt <file>` to confirm a file is properly
  encrypted (decrypted output should differ from the file
  contents)

## FAQ

**Q: What happens if I run `terragrunt plan` without the secret
file?**
A: The `parse_sops_yaml_to_json.sh` script returns `{}`
when the file is missing. Terraform uses the variable defaults
defined in the module, allowing plans to succeed without secrets.

**Q: How do I know which AWS account to log in to?**
A: Log in to the platform account where the SOPS Terraform
module was deployed. The KMS key ARN is recorded in
`.env.sample` under `SOPS_KMS_ARN`.

**Q: Can I use SOPS with a different KMS key?**
A: Yes. Set the `SOPS_KMS_ARN` environment variable to the
desired key ARN before running `sops --encrypt`. The Terraform
SOPS module creates the default KMS key during initial setup.

**Q: How do I add a new secret file to the repository?**
A: Create a `.sample` file following the naming convention
`secrets.<purpose>.sops.yml.sample`, add the standardized SOPS
header comment, and ensure the corresponding
`secrets.<purpose>.sops.yml` is covered by the `.gitignore`
pattern `secrets.*.sops.yml`.

## References

- [SOPS](https://github.com/getsops/sops): Secrets OPerationS, a tool for managing secrets
- [AWS KMS](https://docs.aws.amazon.com/kms/latest/developerguide/overview.html): AWS Key Management Service developer guide
- [Terraform SOPS module](/infra/terraform/aws/modules/sops/): The SOPS KMS key Terraform module in this repository
- [SOPS decryption script](/scripts/bash/terraform/parse_sops_yaml_to_json.sh): The script used by Terragrunt to decrypt SOPS files
