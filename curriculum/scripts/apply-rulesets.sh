#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# Apply one ruleset JSON to a list of repositories.
#
#   bash curriculum/scripts/apply-rulesets.sh <ruleset.json> <owner/repo> [<owner/repo> ...]
#
# For each repository the script creates the ruleset, or updates it in place
# when a ruleset with the same name already exists. This is the pattern the
# Enterprise org-wide ruleset automates: one policy file, applied everywhere.
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "usage: $0 <ruleset.json> <owner/repo> [<owner/repo> ...]" >&2
  exit 2
fi

ruleset_file="$1"
shift

if [ ! -f "$ruleset_file" ]; then
  echo "ruleset file not found: $ruleset_file" >&2
  exit 1
fi

if ! jq empty "$ruleset_file" 2>/dev/null; then
  echo "ruleset file is not valid JSON: $ruleset_file" >&2
  exit 1
fi

name="$(jq -r '.name // empty' "$ruleset_file")"
if [ -z "$name" ]; then
  echo "ruleset file must contain a name" >&2
  exit 1
fi

failed=0
for repo in "$@"; do
  existing="$(gh api "repos/${repo}/rulesets" \
    --jq ".[] | select(.name == \"${name}\") | .id" 2>/dev/null | head -1 || true)"

  if [ -n "$existing" ]; then
    if gh api --method PUT "repos/${repo}/rulesets/${existing}" --input "$ruleset_file" >/dev/null; then
      printf 'updated  %-40s %s (ruleset %s)\n' "$repo" "$name" "$existing"
    else
      printf 'FAILED   %-40s %s\n' "$repo" "$name" >&2
      failed=$((failed + 1))
    fi
  else
    if gh api --method POST "repos/${repo}/rulesets" --input "$ruleset_file" >/dev/null; then
      printf 'created  %-40s %s\n' "$repo" "$name"
    else
      printf 'FAILED   %-40s %s\n' "$repo" "$name" >&2
      failed=$((failed + 1))
    fi
  fi
done

if [ "$failed" -ne 0 ]; then
  echo "$failed repository(ies) failed" >&2
  exit 1
fi
