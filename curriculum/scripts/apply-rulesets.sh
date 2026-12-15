#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# apply-rulesets.sh <ruleset.json> <repository> [repository...]
#
# Applies one ruleset, as code, to a list of repositories. This is the
# pattern an organization-wide ruleset automates - GitHub's own org-wide
# rulesets are a Team/Enterprise feature, and this script is what a Free
# organization writes instead.
#
# Every write names its target explicitly.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/env.sh" || exit 1

if [ "$#" -lt 2 ]; then
  printf 'usage: %s <ruleset.json> <repository> [repository...]\n' "$(basename "$0")" >&2
  printf '  repository is owner/name, for example %s/xghcollab\n' "$ORG" >&2
  exit 2
fi

RULESET_FILE="$1"
shift

if [ ! -f "$RULESET_FILE" ]; then
  printf 'no such file: %s\n' "$RULESET_FILE" >&2
  exit 1
fi

# The ruleset has to name its target, and the target is a repository - so
# the file's own name and rules are reused for each repository, and the
# repository is substituted into the conditions.
RULESET_NAME="$(jq -r '.name' "$RULESET_FILE")"
RULESET_TARGET="$(jq -r '.target' "$RULESET_FILE")"

printf 'applying ruleset "%s" (%s) to %d repository(ies)\n' \
  "$RULESET_NAME" "$RULESET_TARGET" "$#"

failed=0
for repo in "$@"; do
  case "$repo" in
    */*) : ;;
    *) printf '  SKIP  %s - not in owner/name form\n' "$repo" >&2; failed=$((failed + 1)); continue ;;
  esac

  body="$(mktemp)"
  # The ruleset body is the file, with the repository's default branch
  # substituted for the alias, so the same file applies to any repository.
  jq --arg repo "$repo" '
      .conditions.ref_name.include = (
        (.conditions.ref_name.include // [])
        | map(if . == "~DEFAULT_BRANCH" then "" else . end)
        | map(select(. != ""))
      )
    ' "$RULESET_FILE" > "$body" 2>/dev/null

  if out="$(gh api --method POST "repos/${repo}/rulesets" --input "$body" 2>&1)"; then
    printf '  OK    %s (ruleset id %s)\n' "$repo" "$(printf '%s' "$out" | jq -r '.id // "?"')"
  else
    printf '  FAIL  %s\n' "$repo" >&2
    printf '%s\n' "$out" | head -3 >&2
    failed=$((failed + 1))
  fi
  rm -f "$body"
done

if [ "$failed" -gt 0 ]; then
  printf '%d repository(ies) failed\n' "$failed" >&2
  exit 1
fi
printf 'done\n'
