# Release management with Release Please

This document explains how we use Release Please to manage releases, ensure proper versioning, and maintain a comprehensive changelog.

## What is Release Please?

Release Please automates the release process by creating and maintaining release pull requests based on [Conventional Commits](https://www.conventionalcommits.org/). When developers merge code into the main branch, Release Please:

1. Analyzes commit messages
1. Updates the CHANGELOG.md file
1. Increments version numbers following semantic versioning rules
1. Creates or updates a release pull request
1. After merging the release PR, generates git tags and GitHub Releases

## Semantic versioning

We follow [Semantic Versioning 2.0.0](https://semver.org/) for version numbers in the format `MAJOR.MINOR.PATCH`:

- **MAJOR**: Incremented for incompatible API changes
- **MINOR**: Incremented for new functionality with backward compatibility
- **PATCH**: Incremented for backward compatible bug fixes

Using semantic versioning provides these benefits:

- Clear communication about the impact of changes to users
- Predictable upgrade paths for dependent projects
- Automation of dependency management through version constraints
- Simple identification of breaking changes through the version number alone

## PR requirements

For our release process to work:

1. **PRs must use squash merging**: All changes in a PR get combined into a single commit
1. **PR titles must follow Conventional Commits format**: The PR title becomes the commit message
1. **PR titles are automatically generated**: Based on branch names through GitHub Actions

Here's how the automatic PR title generation works:

| Branch Name | Generated PR Title | Version Impact |
|-------------|-------------------|----------------|
| `feat/issue-123/frontend-add-login` | `feat(frontend): add login` | Increases MINOR version |
| `fix/issue-456/frontend-fix-layout` | `fix(frontend): fix layout` | Increases PATCH version |

> [!IMPORTANT]
> Breaking changes (e.g., `feat!: redesign api`) should be manually added to the PR title after the automatic title generation

## Version bump rules

Release Please automatically increments version numbers based on commit types:

- `fix:` commits increase the PATCH version (e.g., 1.0.0 → 1.0.1)
- `feat:` commits increase the MINOR version (e.g., 1.0.0 → 1.1.0)
- Commits with `!` after the type or scope (e.g., `feat!:` or `feat(api)!:`) increase the MAJOR version (e.g., 1.0.0 → 2.0.0)

When commits include different types, Release Please uses the highest impact change to determine the version increment.

## Release workflow

1. **Creating changes**:
   - Create a branch with appropriate prefix (feature, bugfix, etc.)
   - Make your changes and commit locally
   - Push branch and create a pull request

1. **PR automation**:
   - GitHub Actions automatically sets the PR title based on branch name
   - The PR title follows Conventional Commits format

1. **Review and merge**:
   - After review, squash merge the PR to main
   - The PR title becomes the squash commit message

1. **Release process**:
   - Release Please detects the new commit on main
   - Creates or updates the Release PR with changelog updates
   - Updates version numbers according to semantic versioning rules

1. **Completing release**:
   - After the Release PR merges, Release Please:
   - Creates a git tag with the new version
   - Generates GitHub Release notes based on the changelog
   - Makes the new version available for deployment

## Changelog management

Release Please automatically categorizes changes in the CHANGELOG.md file based on commit types:

- Features (feat)
- Bug Fixes (fix)
- Documentation (docs)
- And other categories defined in our configuration

Each changelog entry includes:

- The change description from the commit message
- The commit hash for reference
- The scope, if provided in the commit message

## Configuration

Our Release Please configuration is in `release-please-config.json`, which defines:

- The release type
- Changelog section headings
- Version bump rules
- Commit/release search depths

## Benefits of this approach

- **Automated version management**: No manual version bumping
- **Consistent changelog format**: All changes documented in the same format
- **Clear release contents**: Each release has well-documented changes
- **Predictable versioning**: Users understand the impact of updates
- **Enforced conventions**: Ensures commit messages follow standards
- **Simplified release process**: Reduces manual steps and human error

## FAQ

**Q: Why must we use squash merging?**
A: Squash merging ensures that each pull request appears as a single, clean commit in the main branch history, making the changelog more readable and version bumping more predictable.

**Q: What happens if my PR contains different types of changes?**
A: The PR title determines the version impact. Choose the type with the highest impact (feat `>` fix `>` docs, etc.) for the PR title.

**Q: Can I manually edit the CHANGELOG.md file?**
A: No. Release Please manages the CHANGELOG.md file automatically. Manual edits will be overwritten.
