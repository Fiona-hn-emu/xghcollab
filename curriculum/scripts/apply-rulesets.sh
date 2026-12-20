#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# apply-rulesets.sh — apply one ruleset file to many repositories.
#
# Usage: apply-rulesets.sh <ruleset-file> <repo> [<repo>...]
#        apply-rulesets.sh <ruleset-file> --org <login>   [--dry-run]
#
# This is the pattern an organization-wide ruleset automates. On GitHub
# Enterprise an administrator creates one ruleset at the organization level and
# it governs every repository at once; on every other plan the same effect is
# produced by a script that walks the repositories and applies the same file
# to each of them. This script is that script.
#
# ------------------------------------------------------------------
# A RULESET IS MATCHED TO A FILE BY NAME
# ------------------------------------------------------------------
# The file's "name" is the key:
#
#   no ruleset with that name  -> create one   (POST)
#   exactly one                -> replace it    (PUT)
#   more than one              -> refuse        (an ambiguous name is not
#                                                 something to guess at)
#
# Running it twice leaves the same state behind. A policy script that quietly
# created a second ruleset with the same name would fill the repository with
# duplicates, one per run.
#
# ------------------------------------------------------------------
# WHAT THE PLATFORM DOES WITH THE FILE
# ------------------------------------------------------------------
# The file is the request body, sent as it is. GitHub's ruleset PUT is a
# PARTIAL update, and the rule is not the same for every kind of field:
#
#   * a field the file omits is preserved        (enforcement, conditions)
#   * an array the file includes replaces the whole array  (rules,
#     bypass_actors)
#   * a rule parameter the file omits is preserved, not reset to a default
#   * an explicitly empty array wipes the collection
#
# So "the file is the body" is true; "the ruleset ends up equal to the file"
# is not. A file that leaves out allowed_merge_methods does not remove it from
# the live ruleset — it leaves it alone.
#
# ------------------------------------------------------------------
# THE FILE IS PORTABLE ACROSS ONE ORGANIZATION
# ------------------------------------------------------------------
# A bypass actor is an id, and a TEAM's id only means something inside the
# organization that owns the team. GitHub refuses a ruleset that names a team
# from another organization:
#
#   HTTP 422: Actor team-core team must be part of the ruleset source or
#             owner organization
#
# So one ruleset file applies to every repository of one organization, and not
# across organizations. The Enterprise feature has the same boundary and
# hides it, because there the ruleset lives in the organization too.
#
# ------------------------------------------------------------------
# EXIT STATUS
# ------------------------------------------------------------------
# 0 when every target was applied, 1 when any target failed. A failure on one
# repository does not stop the others: a policy sweep across twenty
# repositories should tell you about twenty repositories, not about the first
# one.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./env.sh
source "${SCRIPT_DIR}/env.sh" || exit 1

# jq on Windows writes CRLF. The kit's jq_lines strips it; this script reads
# jq's output line by line, so it uses the same helper.
jq_lines() { jq "$@" | tr -d '\r'; }

# The API's own explanation, on one line. gh prints the error body to stdout
# and its own one-line summary to stderr, and only the body says WHY: for a
# ruleset that is refused, the reason is in "errors", not in "message".
why() {
  local msg
  msg="$(printf '%s' "$1" | jq_lines -r \
        '"HTTP \(.status // "?"): \(if (.errors // []) | length > 0 then (.errors | join("; ")) else (.message // "unknown error") end)"' \
        2>/dev/null)"
  [ -n "$msg" ] || msg="$(printf '%s' "$1" | head -n 1)"
  [ -n "$msg" ] || msg="no response from the API"
  printf '%s' "$msg"
}

die() {
  printf 'apply-rulesets.sh: %s\n' "$1" >&2
  exit 2
}

usage() {
  cat <<'EOF'
Usage:
  apply-rulesets.sh <ruleset-file> <repo> [<repo>...]
  apply-rulesets.sh <ruleset-file> --org <login> [--dry-run]

  --dry-run   print what would be written; change nothing

A bare repository name is resolved against the organization from env.sh.
EOF
}

FILE=""
REPOS=()
ORG_TARGET=""
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --org)
      [ $# -ge 2 ] || die "--org needs an organization login"
      ORG_TARGET="$2"
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    --*) die "unknown option: $1" ;;
    *)
      if [ -z "$FILE" ]; then
        FILE="$1"
      else
        REPOS+=("$1")
      fi
      shift
      ;;
  esac
done

[ -n "$FILE" ] || { usage >&2; die "no ruleset file given"; }
[ -f "$FILE" ] || die "no such file: ${FILE}"

# The name is how a ruleset is matched to a file, so it is the one field the
# script has to have. jq parses the file on the way through, so a file that is
# not JSON fails here with jq's own message, instead of failing later as an
# opaque 422.
NAME="$(jq_lines -r '.name // empty' "$FILE")" || die "${FILE} is not valid JSON"
[ -n "$NAME" ] || die "${FILE} has no \"name\""

# --- targets ---------------------------------------------------------------

if [ -n "$ORG_TARGET" ]; then
  while IFS= read -r r; do
    [ -n "$r" ] && REPOS+=("$r")
  done < <(gh api --paginate "orgs/${ORG_TARGET}/repos?per_page=100" \
             --jq '.[] | select(.archived == false) | .full_name')
fi

[ ${#REPOS[@]} -gt 0 ] || die "no repositories given"

# A bare name is resolved against the organization this kit targets.
for i in "${!REPOS[@]}"; do
  case "${REPOS[$i]}" in
    */*) ;;
    *) REPOS[$i]="${ORG}/${REPOS[$i]}" ;;
  esac
done

# --- apply -----------------------------------------------------------------

created=0
updated=0
failed=0

for repo in "${REPOS[@]}"; do
  printf '\n== %s\n' "$repo"

  ids="$(gh api "repos/${repo}/rulesets" 2>/dev/null \
          | jq_lines -r --arg n "$NAME" '.[] | select(.name == $n) | .id')"

  case "$(printf '%s' "$ids" | wc -w | tr -d ' ')" in
    0) action=create; id="" ;;
    1) action=replace; id="$ids" ;;
    *)
      printf '   FAILED  more than one ruleset is named "%s" — refusing to guess which to replace\n' "$NAME"
      failed=$((failed + 1))
      continue
      ;;
  esac

  if [ "$DRY_RUN" -eq 1 ]; then
    if [ "$action" = create ]; then
      printf '   would create the ruleset\n'
    else
      printf '   would replace the ruleset (id %s)\n' "$id"
    fi
    continue
  fi

  if [ "$action" = create ]; then
    if out="$(gh api --method POST "repos/${repo}/rulesets" --input "$FILE" 2>/dev/null)"; then
      printf '   created ruleset "%s" (id %s)\n' "$NAME" "$(printf '%s' "$out" | jq_lines -r '.id')"
      created=$((created + 1))
    else
      printf '   FAILED  could not create: %s\n' "$(why "$out")"
      failed=$((failed + 1))
    fi
  else
    if out="$(gh api --method PUT "repos/${repo}/rulesets/${id}" --input "$FILE" 2>/dev/null)"; then
      printf '   replaced ruleset "%s" (id %s)\n' "$NAME" "$id"
      updated=$((updated + 1))
    else
      printf '   FAILED  could not replace: %s\n' "$(why "$out")"
      failed=$((failed + 1))
    fi
  fi
done

printf '\n---- summary ----\n'
printf 'created  %d\n' "$created"
printf 'updated  %d\n' "$updated"
printf 'failed   %d\n' "$failed"
[ "$failed" -eq 0 ]
