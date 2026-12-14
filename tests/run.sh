#!/usr/bin/env bash
set -euo pipefail
script="$(cd "$(dirname "$0")/.." && pwd)/run.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH" GITHUB_OUTPUT="$tmp/output" ARG_LOG="$tmp/args"
cat > "$tmp/git-tag-inc" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1:-}" == --help ]]; then echo '-output-tag'; exit 0; fi
printf '%s\n' "$@" > "$ARG_LOG"
if [[ "${FAIL:-}" == true ]]; then exit 3; fi
printf '%s\n' "${RESULT:-v1.2.3}"
EOF
chmod +x "$tmp/git-tag-inc"
export TAG_OPERATION=prepare-release TAG_REMOTE=upstream TAG_BRANCH=release/main
export TAG_COMMIT=0123456789012345678901234567890123456789 TAG_ACTION='patch rc'
export TAG_DRY_RUN=true TAG_NAMING_MODE=legacy
bash "$script"
printf '%s\n' prepare-release --remote upstream --mode legacy --branch release/main --commit "$TAG_COMMIT" --dry patch rc > "$tmp/expected"
cmp "$ARG_LOG" "$tmp/expected"
grep -Fx 'version=v1.2.3' "$GITHUB_OUTPUT"

export TAG_OPERATION=local TAG_ACTION='patch ; $(touch never-created)'
(cd "$tmp"; bash "$script")
test ! -e "$tmp/never-created"
printf '%s\n' --output-tag patch ';' '$(touch' 'never-created)' > "$tmp/expected"
cmp "$ARG_LOG" "$tmp/expected"

: > "$GITHUB_OUTPUT"
if FAIL=true bash "$script"; then exit 1; fi
test ! -s "$GITHUB_OUTPUT"
if TAG_OPERATION=plan-release RESULT='not a tag' bash "$script"; then exit 1; fi
test ! -s "$GITHUB_OUTPUT"
