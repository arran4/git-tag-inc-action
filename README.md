# git-tag-inc GitHub Action

This GitHub Action downloads and installs [`git-tag-inc`](https://github.com/arran4/git-tag-inc), and optionally runs it. Version selection and tag preparation are CLI features; the Action does not implement a separate release policy.

## Usage

```yaml
name: Example workflow
on: [push]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Use git-tag-inc Action
        uses: arran4/git-tag-inc-action@v1
        with:
          # Optional: specify an action
          action: 'patch'

      - name: Use git-tag-inc Action (Minor)
        uses: arran4/git-tag-inc-action@v1
        with:
          action: 'minor'

      - name: Use git-tag-inc Action (Combination)
        uses: arran4/git-tag-inc-action@v1
        with:
          action: 'patch rc2'

      - name: Use git-tag-inc Action (skip forwards)
        uses: arran4/git-tag-inc-action@v1
        with:
          action: '--skip-forwards test1'

      - name: Use git-tag-inc Action (override ref for dev testing)
        uses: arran4/git-tag-inc-action@v1
        with:
          ref: 'main'

      - name: Use git-tag-inc Action (dry run)
        uses: arran4/git-tag-inc-action@v1
        with:
          action: '--dry patch'

      - name: Use git-tag-inc Action (capture version)
        id: tagger
        uses: arran4/git-tag-inc-action@v1
        with:
          action: 'patch'
      - name: Print captured version
        run: echo "The new version is ${{ steps.tagger.outputs.version }}"
```

```yaml
on:
  workflow_dispatch:
    inputs:
      action:
        description: 'The action to run with git-tag-inc'
        type: choice
        required: true
        default: 'patch'
        options:
          - patch
          - minor
          - major
          - release
          - test
          - uat
          - alpha
          - beta
          - rc
          - next

jobs:
  tag:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Run git-tag-inc
        uses: arran4/git-tag-inc-action@v1
        with:
          action: ${{ github.event.inputs.action }}
```

### Install only

The Action can install the CLI for existing shell steps without running it:

```yaml
- uses: arran4/git-tag-inc-action@v1
  with:
    mode: install
- run: git-tag-inc --print-version-only minor
```

### Stable release selection and remote preparation

With a CLI release supporting the additional flags in the
[git-tag-inc documentation](https://github.com/arran4/git-tag-inc), use the
same `action` argument or run the CLI directly after installation.

```yaml
- name: Prepare a release tag after validation
  id: tagger
  uses: arran4/git-tag-inc-action@main
  with:
    mode: run
    action: --remote origin --branch main --commit ${{ github.sha }} --stable-base --push minor
- name: Consume tag
  env:
    TAG: ${{ steps.tagger.outputs.version }}
  run: printf '%s\n' "$TAG"
```

The example uses a development Action reference and assumes the compatible CLI
was previously installed. Pin a released Action and CLI version when available.
The caller must provide Git credentials, the exact validated commit, release
serialization and required permissions. The caller still owns publication.
For workflow-token-created tags, dispatch the publisher in tag context.

For calculation without mutation, use `--stable-base --print-version-only`.
For recovery, use `--remote origin --branch main --commit SHA --existing-tag
v1.2.3`. For an explicitly selected new or existing tag, use `--tag` and
`--push`. See the CLI documentation for semantics.

## Inputs

| Name | Description | Default | Required |
|---|---|---|---|
| `version` | The version of `git-tag-inc` to install (e.g. `latest`, `v0.0.18`). | `latest` | No |
| `github-token` | GitHub token to authenticate API requests to prevent rate limiting. | `${{ github.token }}` | No |
| `ref` | The branch, tag, or ref to run from instead of downloading a specific version (e.g., `main`, `v0.0.18`). This overrides `version` and builds from source using go install for dev testing purposes. | `''` | No |
| `action` | Whitespace-separated `git-tag-inc` arguments; shell expansion, quoting and evaluation are not performed. | `''` | No |
| `mode` | The execution mode: `install`, `install and run`, or `run`. | `install and run` | No |

## Outputs

| Name | Description |
|---|---|
| `version` | Exact tag returned by a compatible CLI; old releases fall back to the previous Git history lookup for ordinary tagging only. No misleading version is emitted for an old dry run. |

## Action releases

The repository's CI/CD workflow supports a manual build or release and
publication in immutable tag context. Select release and provide the explicit
Action version (for example v1.3, preserving the existing two-component
Action release convention). No moving major alias is updated automatically.

## License

This action is distributed under the same terms as the `git-tag-inc` tool itself. See the `LICENSE` file for details.
