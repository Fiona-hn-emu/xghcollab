#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# check-branch-name.sh — fail unless the head branch of a pull request
# follows the convention.
#
#   ^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$
#
# "hotfix" and "lab" are not optional: the hotfix lab creates a hotfix/…
# branch, and the kit's own branches are lab/NN-slug. A pattern that rejects
# them rejects the curriculum's own branches.
#
# Reads: GITHUB_HEAD_REF.
set -uo pipefail

printf 'DEBUG: running %s
' "$0" >&2
env | grep -i 'HEAD_REF\|GITHUB_REF\|GITHUB_HEAD' >&2
printf 'DEBUG: GITHUB_HEAD_REF=[%s] PR_HEAD_REF=[%s]
' "${GITHUB_HEAD_REF:-UNSET}" "${PR_HEAD_REF:-UNSET}" >&2
BRANCH="${GITHUB_HEAD_REF:-}"
if [ -z "$BRANCH" ]; then
  printf 'check-branch-name: GITHUB_HEAD_REF must be set\n' >&2
  exit 2
fi

if printf '%s' "$BRANCH" | grep -qE '^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$'; then
  printf 'check-branch-name: %s follows the convention\n' "$BRANCH"
  exit 0
fi

printf 'check-branch-name: %s does not follow the convention\n' "$BRANCH" >&2
printf '  expected: ^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$\n' >&2
exit 1
