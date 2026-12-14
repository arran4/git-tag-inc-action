#!/usr/bin/env bash
set -euo pipefail

# The compatibility action string is a whitespace-separated argument vector,
# never a shell command. Reject embedded line breaks; no eval or glob expansion.
action=${TAG_ACTION:-}
if [[ "$action" == *$'\n'* || "$action" == *$'\r'* ]]; then
  echo 'action must be a single line of arguments' >&2
  exit 2
fi
read -r -a commands <<< "$action"
operation=${TAG_OPERATION:-local}
args=()
case "$operation" in
  local)
    help=$(git-tag-inc --help 2>&1 || true)
    if [[ "$help" == *-output-tag* ]]; then
      args+=(--output-tag)
    fi
    args+=("${commands[@]}")
    ;;
  plan-release|prepare-release)
    args+=("$operation" --remote "${TAG_REMOTE:-origin}" --mode "${TAG_NAMING_MODE:-legacy}")
    if [[ -n "${TAG_BRANCH:-}" ]]; then args+=(--branch "$TAG_BRANCH"); fi
    if [[ -n "${TAG_COMMIT:-}" ]]; then args+=(--commit "$TAG_COMMIT"); fi
    if [[ -n "${TAG_EXISTING:-}" ]]; then args+=(--existing-tag "$TAG_EXISTING"); fi
    case "${TAG_DRY_RUN:-false}" in
      true) args+=(--dry);;
      false) ;;
      *) echo 'dry-run must be true or false' >&2; exit 2;;
    esac
    args+=("${commands[@]}")
    ;;
  *) echo "Unknown operation: $operation" >&2; exit 2;;
esac

result=$(git-tag-inc "${args[@]}")
if [[ -n "$result" ]]; then printf '%s\n' "$result"; fi
if [[ "$result" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$ ]]; then
  printf 'version=%s\n' "$result" >> "${GITHUB_OUTPUT:?}"
elif [[ "$operation" != local ]]; then
  echo 'git-tag-inc did not return an exact tag; use a CLI version supporting release operations' >&2
  exit 1
elif [[ -n "$action" ]]; then
  echo 'No exact local tag result returned (older CLI or non-tag operation)' >&2
fi
