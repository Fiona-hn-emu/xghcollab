#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Reconstructs the audit trail from the public API.
# Usage: audit-trail.sh [--format text|json] [--since 90d]
#
# Sections: merged pull requests, reviews per pull request, commits that reached
# the default branch, deployments, workflow runs, rulesets in force, and rule
# bypass candidates.
#
# A bypass is inferred from a merge that carries no approving review: there is
# no bypass-events endpoint on the Free plan, so the absence of an approving
# review is the signal an --admin merge leaves behind. Lab 12 extends this
# script with path filtering and per-rule attribution; the --since window and
# the bypass heuristic seeded here are its starting point.
#
# Every section is read from the API. If a section cannot be read — no token,
# a missing scope, an unreachable repository — the failure is counted and the
# script exits non-zero, so a broken environment can never look like an empty
# audit trail.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# PATH_FILTER, when set, keeps only the pull requests that touched a file
# under that path prefix. It is defaulted here, before the arguments are
# parsed, so that --path has something to set.
PATH_FILTER=""

# shellcheck source=./env.sh
source "${SCRIPT_DIR}/env.sh" || exit 1

FORMAT="text"
SINCE="90d"
while [ $# -gt 0 ]; do
  case "$1" in
    --path)
      [ $# -ge 2 ] || { echo "--path needs a value (a path prefix)" >&2; exit 2; }
      PATH_FILTER="$2"; shift 2 ;;
    --format)
      [ $# -ge 2 ] || { echo "--format needs a value (text or json)" >&2; exit 2; }
      FORMAT="$2"; shift 2 ;;
    --since)
      [ $# -ge 2 ] || { echo "--since needs a value (for example 90d)" >&2; exit 2; }
      SINCE="$2"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

case "$FORMAT" in
  text|json) ;;
  *) echo "unknown --format: $FORMAT (use text or json)" >&2; exit 2 ;;
esac

# --since takes a window (90d, 12w, 6m) and becomes an ISO-8601 cutoff. The
# cutoff is passed to the API as `since=` on the endpoints that support it, and
# applied locally to the pull-request list, whose endpoint does not filter on
# `since` itself.
SINCE_DAYS=""
case "$SINCE" in
  *d) SINCE_DAYS="${SINCE%d}" ;;
  *w) SINCE_DAYS=$(( ${SINCE%w} * 7 )) ;;
  *m) SINCE_DAYS=$(( ${SINCE%m} * 30 )) ;;
esac
case "$SINCE_DAYS" in
  ''|*[!0-9]*)
    echo "unknown --since window: $SINCE (use 90d, 12w or 6m)" >&2
    exit 2 ;;
esac
SINCE_ISO="$(jq -nr --argjson days "$SINCE_DAYS" '(now - ($days * 86400)) | floor | todate')"

FAILED_SECTIONS=0
FAILED_NAMES=""

# api_pages <endpoint> — every page of a REST endpoint, wrapped in an outer
# JSON array. gh api --paginate --slurp is what makes one jq pass see all of
# the pages instead of only the first hundred.
api_pages() {
  gh api --paginate --slurp "$1" 2>/dev/null
}

# jq_lines <jq arguments...> — jq with CRLF line endings removed.
#
# The jq binary for Windows writes its output with CRLF endings, because
# stdout is in text mode there. A trailing \r that reaches a pull request
# number ends up inside an API URL, the request then asks for a resource that
# does not exist, and the section is reported as unreadable. Strip the CRs
# before the output is parsed line by line. On a platform whose jq writes LF
# this changes nothing.
jq_lines() {
  jq "$@" | tr -d '\r'
}

# fetch <name> <endpoint> <variable> <jq-filter> [jq arguments...]
# Reads one section of the audit trail into <variable>. A read that fails is
# counted and leaves the variable empty, so the failure is visible in the
# output and in the exit status.
fetch() {
  local name="$1" endpoint="$2" variable="$3" filter="$4"
  shift 4
  local pages="" value=""
  if ! pages="$(api_pages "$endpoint")"; then
    printf 'audit-trail.sh: could not read %s (%s)\n' "$name" "$endpoint" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} ${name}"
    printf -v "$variable" '%s' '[]'
    return 1
  fi
  if ! value="$(printf '%s' "$pages" | jq "$@" "$filter")"; then
    printf 'audit-trail.sh: could not parse %s (%s)\n' "$name" "$endpoint" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} ${name}"
    printf -v "$variable" '%s' '[]'
    return 1
  fi
  printf -v "$variable" '%s' "$value"
  return 0
}

# The default branch is read once, from the API, and reused below.
if ! DEFAULT_BRANCH="$(gh api "repos/${REPO_SLUG}" --jq .default_branch 2>/dev/null)" || [ -z "$DEFAULT_BRANCH" ]; then
  printf 'audit-trail.sh: could not read the default branch of %s\n' "$REPO_SLUG" >&2
  exit 1
fi

# 1. Merged pull requests, within the window.
merged_prs='[]'
fetch "merged pull requests" \
  "repos/${REPO_SLUG}/pulls?state=closed&per_page=100&since=${SINCE_ISO}" merged_prs \
  '[.[][] | select(.merged_at != null) | select(.merged_at >= $since) | {number, title, author: .user.login, base: (.base.ref // "-"), merged_at, merged_by: (.merged_by.login // "-")}]' \
  --arg since "$SINCE_ISO"

# 1a. The list endpoint returns merged_by as null; read each pull request to
# learn who merged it. That is the field which attributes a bypass to the
# account that performed the merge.
enriched_prs='[]'
for pr in $(printf '%s' "$merged_prs" | jq_lines -r '.[].number'); do
  merged_by='-'
  merged_by_id='null'
  if pr_detail="$(gh api "repos/${REPO_SLUG}/pulls/${pr}" 2>/dev/null)" && [ -n "$pr_detail" ]; then
    merged_by="$(printf '%s' "$pr_detail" | jq -r '.merged_by.login // "-"')"
    merged_by_id="$(printf '%s' "$pr_detail" | jq -c '.merged_by.id // null')"
  else
    printf 'audit-trail.sh: could not read pull request #%s\n' "$pr" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} pull(#${pr})"
  fi
  enriched_prs="$(printf '%s' "$enriched_prs" | jq --argjson pr "$pr" --argjson base "$merged_prs" \
    --arg login "$merged_by" --argjson id "$merged_by_id" \
    '. + [$base[] | select(.number == $pr) | . + {merged_by: $login, merged_by_id: $id}]')"
done
merged_prs="$enriched_prs"

# 1b. Path filtering: keep the pull requests that touched a file under the
# path prefix. The files API is per pull request, so this is one call each -
# and it is the call that answers "which pull requests touched src/domain/".
if [ -n "$PATH_FILTER" ]; then
  kept_numbers='[]'
  for pr in $(printf '%s' "$merged_prs" | jq_lines -r '.[].number'); do
    pr_files="$(api_pages "repos/${REPO_SLUG}/pulls/${pr}/files?per_page=100"       | jq '[.[][] | .filename]' 2>/dev/null)" || pr_files='[]'
    if printf '%s' "$pr_files" | jq_lines -e --arg p "$PATH_FILTER"       'any(.[]; startswith($p))' >/dev/null 2>&1; then
      kept_numbers="$(printf '%s' "$kept_numbers" | jq --argjson n "$pr" '. + [$n]')"
    fi
  done
  merged_prs="$(printf '%s' "$merged_prs" | jq --argjson nums "$kept_numbers"     '[.[] | select(.number as $n | $nums | index($n))]')"
  printf 'audit-trail.sh: %s pull request(s) touched %s
'     "$(printf '%s' "$merged_prs" | jq 'length')" "$PATH_FILTER" >&2
fi

# 2. The reviews of every merged pull request.
reviews='[]'
for pr in $(printf '%s' "$merged_prs" | jq_lines -r '.[].number'); do
  pr_reviews='[]'
  if ! pr_reviews="$(api_pages "repos/${REPO_SLUG}/pulls/${pr}/reviews?per_page=100" \
    | jq '[.[][] | {state, reviewer: .user.login, submitted_at}]')"; then
    printf 'audit-trail.sh: could not read reviews for pull request #%s\n' "$pr" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} reviews(#${pr})"
    continue
  fi
  reviews="$(printf '%s' "$reviews" | jq --argjson pr "$pr" --argjson revs "$pr_reviews" \
    '. + [$revs[] | . + {pull_request: $pr}]')"
done

# 3. Commits that reached the default branch.
commits='[]'
fetch "commits" \
  "repos/${REPO_SLUG}/commits?sha=${DEFAULT_BRANCH}&per_page=100&since=${SINCE_ISO}" commits \
  '[.[][] | {sha: .sha, date: .commit.author.date, message: (.commit.message | split("\n")[0])}]'

# 4. Deployments.
deployments='[]'
fetch "deployments" \
  "repos/${REPO_SLUG}/deployments?per_page=100&since=${SINCE_ISO}" deployments \
  '[.[][] | {environment, created_at, creator: (.creator.login // "-"), ref, task}]'

# 5. Workflow runs.
workflow_runs='[]'
fetch "workflow runs" \
  "repos/${REPO_SLUG}/actions/runs?per_page=100" workflow_runs \
  '[.[] | .workflow_runs[] | {name, status, conclusion, head_branch, created_at}]'

# 6. Rulesets in force.
rulesets='[]'
fetch "rulesets" \
  "repos/${REPO_SLUG}/rulesets?per_page=100" rulesets \
  '[.[][] | {id, name, target, enforcement, refs: ([.conditions.ref_name.include[]?] | join(","))}]'

# 6b. Ruleset definitions, so a bypass can be attributed to the rule that was
# actually skipped instead of merely to "some rule". The list endpoint above
# does not include rules or bypass actors.
ruleset_details='[]'
for rs_id in $(printf '%s' "$rulesets" | jq_lines -r '.[].id'); do
  rs_detail=''
  if ! rs_detail="$(gh api "repos/${REPO_SLUG}/rulesets/${rs_id}" 2>/dev/null)" || [ -z "$rs_detail" ]; then
    printf 'audit-trail.sh: could not read ruleset #%s\n' "$rs_id" >&2
    FAILED_SECTIONS=$((FAILED_SECTIONS + 1))
    FAILED_NAMES="${FAILED_NAMES} ruleset(#${rs_id})"
    continue
  fi
  ruleset_details="$(printf '%s' "$ruleset_details" | jq --argjson detail "$rs_detail" \
    '. + [$detail | {id, name, target, enforcement, created_at, conditions, bypass_actors, rules}]')"
done

# 6c. Classic branch protection (optional: absent or unreadable protection is
# not an audit failure, but when present its approval rules are attributed).
classic_protection='null'
if classic_raw="$(gh api "repos/${REPO_SLUG}/branches/${DEFAULT_BRANCH}/protection" 2>/dev/null)"; then
  classic_protection="$(printf '%s' "$classic_raw" | jq \
    '{required_pull_request_reviews: (.required_pull_request_reviews // null)}' 2>/dev/null)" || classic_protection='null'
fi

# 7. Rule bypass candidates: merges that carry no approving review. Each
# candidate is attributed to the specific rule(s) the merge skipped: the
# matching active ruleset's pull_request approval rule and, when present, the
# classic branch protection approval rules. A ruleset created after the merge
# is not attributed to it (it was not in force yet). A bypass actor on the
# ruleset is listed as well, and matched against the account that merged.
bypasses="$(printf '%s' "$merged_prs" | jq --argjson reviews "$reviews" \
  '[.[] | . as $pr | {number: $pr.number, title: $pr.title, base: $pr.base, merged_at: $pr.merged_at, merged_by: $pr.merged_by, merged_by_id: ($pr.merged_by_id // null), approving_reviews: ([$reviews[] | select(.pull_request == $pr.number and .state == "APPROVED")] | length)} | select(.approving_reviews == 0)]')"

bypasses="$(printf '%s' "$bypasses" | jq \
  --argjson ruleset_details "$ruleset_details" \
  --argjson classic "$classic_protection" \
  --arg default_branch "$DEFAULT_BRANCH" '
  def to_epoch:
    sub("\\.[0-9]+"; "")
    | if endswith("Z") then strptime("%Y-%m-%dT%H:%M:%SZ") else strptime("%Y-%m-%dT%H:%M:%S%z") end
    | mktime;

  def in_force($rs; $merged_at):
    (($rs.created_at // null) == null)
    or ((try ($merged_at | to_epoch) catch null) == null)
    or ((try ($rs.created_at | to_epoch) catch null) == null)
    or (($merged_at | to_epoch) >= ($rs.created_at | to_epoch));

  def ref_matches($rs; $base; $default; $merged_at):
    ($rs.enforcement == "active")
    and in_force($rs; $merged_at)
    and (($rs.conditions.ref_name.include // []) | any(
      . == "~ALL"
      or (. == "~DEFAULT_BRANCH" and $base == $default)
      or . == ("refs/heads/" + $base)
    ))
    and (((($rs.conditions.ref_name.exclude // []) | any(
      (. == "~DEFAULT_BRANCH" and $base == $default)
      or . == ("refs/heads/" + $base)
    ))) | not);

  def format_actor($a):
    "\($a.actor_type // "?") \($a.actor_id // "?") (\($a.bypass_mode // "-"))";

  map(. as $pr | ($pr.approving_reviews) as $actual |
    ([ $ruleset_details[] | select(ref_matches(. ; $pr.base; $default_branch; $pr.merged_at)) ]) as $applicable |
    . + {
      bypassed_rules: ([
        $applicable[]
        | . as $rs
        | $rs.rules[]?
        | select(.type == "pull_request")
        | .parameters as $p
        | ($p.required_approving_review_count // 0) as $required
        | if $actual < $required then
            "\($rs.name): pull_request rule (required_approving_review_count=\($required), approving_reviews=\($actual))"
          else empty end
      ] + (
        if (($classic.required_pull_request_reviews // null) == null) or (($applicable | length) == 0) then []
        else
          ([ ($classic.required_pull_request_reviews.required_approving_review_count // 0) as $required
             | if $actual < $required then
                 "classic branch protection: required_approving_review_count (required \($required), approving_reviews=\($actual))"
               else empty end ]
           + [ if ($classic.required_pull_request_reviews.require_code_owner_reviews == true and $actual == 0) then
                 "classic branch protection: require_code_owner_reviews (no approving review)"
               else empty end ])
        end
      ) | unique),
      bypass_actors: ([
        $applicable[]
        | .name as $name
        | (.bypass_actors // [])[]
        | "\($name): \(format_actor(.))"
      ] | unique),
      bypass_actor_matches_merger: (
        ($pr.merged_by_id != null)
        and ([ $applicable[]
               | (.bypass_actors // [])[]
               | select(.actor_type == "User" and .actor_id == $pr.merged_by_id)
             ] | length > 0)
      )
    })')"

if [ "$FORMAT" = "text" ]; then
  echo "=== Merged pull requests ==="
  printf '%-6s %-52s %-16s %-22s %s\n' "PR" "TITLE" "AUTHOR" "MERGED AT" "MERGED BY"
  if [ "$(printf '%s' "$merged_prs" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$merged_prs" | jq_lines -r '.[] | [.number, .title, .author, .merged_at, .merged_by] | @tsv' \
      | while IFS=$'\t' read -r num title author merged merged_by; do
          printf '%-6s %-52s %-16s %-22s %s\n' "$num" "${title:0:52}" "$author" "$merged" "$merged_by"
        done
  fi

  echo
  echo "=== Reviews per pull request ==="
  if [ "$(printf '%s' "$reviews" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$reviews" | jq_lines -r 'group_by(.pull_request)[] | "PR #\(.[0].pull_request): " + (map("\(.state) by \(.reviewer) at \(.submitted_at)") | join("; "))'
  fi

  echo
  echo "=== Commits that reached ${DEFAULT_BRANCH} ==="
  if [ "$(printf '%s' "$commits" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$commits" | jq_lines -r '.[] | [.sha, .date, .message] | @tsv' \
      | while IFS=$'\t' read -r sha date msg; do
          printf '%-9s %-22s %s\n' "${sha:0:8}" "$date" "$msg"
        done
  fi

  echo
  echo "=== Deployments ==="
  if [ "$(printf '%s' "$deployments" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$deployments" | jq_lines -r '.[] | [.environment, .created_at, .creator] | @tsv' \
      | while IFS=$'\t' read -r env created creator; do
          printf '%-14s %-22s %s\n' "$env" "$created" "$creator"
        done
  fi

  echo
  echo "=== Workflow runs ==="
  if [ "$(printf '%s' "$workflow_runs" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$workflow_runs" | jq_lines -r '.[] | [.name, (.conclusion // .status), .head_branch, .created_at] | @tsv' \
      | while IFS=$'\t' read -r name concl branch created; do
          printf '%-16s %-12s %-22s %s\n' "$name" "$concl" "$branch" "$created"
        done
  fi

  echo
  echo "=== Rulesets in force ==="
  if [ "$(printf '%s' "$rulesets" | jq 'length')" -eq 0 ]; then
    echo "(none)"
  else
    printf '%s' "$rulesets" | jq_lines -r '.[] | [.name, .target, .enforcement, .refs] | @tsv' \
      | while IFS=$'\t' read -r name target enforce refs; do
          printf '%-24s %-8s %-10s %s\n' "$name" "$target" "$enforce" "$refs"
        done
  fi

  echo
  echo "=== Rule bypass candidates ==="
  echo "(a merge with no approving review — the signal an --admin merge leaves behind)"
  if [ "$(printf '%s' "$bypasses" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$bypasses" | jq_lines -r '.[] | [.number, .title, .merged_at, .merged_by, (.approving_reviews | tostring)] | @tsv' \
      | while IFS=$'\t' read -r num title merged merged_by approvals; do
          printf '%-6s %-52s %-22s %-16s %s approving review(s)\n' "$num" "${title:0:52}" "$merged" "$merged_by" "$approvals"
        done
  fi

  echo
  echo "=== Rule attribution ==="
  echo "(which rule(s) the bypass candidates skipped, and the ruleset bypass actors)"
  if [ "$(printf '%s' "$bypasses" | jq 'length')" -eq 0 ]; then
    echo "(none in the last ${SINCE})"
  else
    printf '%s' "$bypasses" | jq_lines -r '.[] |
      "PR #\(.number) \(.title) (merged by \(.merged_by))",
      (if (.bypassed_rules | length) == 0 then "  - (no active rule was in force when this PR was merged)" else (.bypassed_rules[] | "  - " + .) end),
      (if (.bypass_actors | length) == 0 then "  bypass actors: (none on the matching ruleset)" else (.bypass_actors[] | "  bypass actor: " + .) end),
      (if .bypass_actor_matches_merger then "  merge account matches the ruleset bypass actor: yes" else "  merge account matches the ruleset bypass actor: no" end)'
  fi
fi

if [ "$FORMAT" = "json" ]; then
  # One JSON document, one key per section. The sections are streamed in and
  # merged, so no section has to fit in a command-line argument.
  {
    jq -n --arg since "$SINCE_ISO" --arg default_branch "$DEFAULT_BRANCH" \
      '{since: $since, default_branch: $default_branch}'
    printf '%s' "$merged_prs"    | jq -c '{merged_pull_requests: .}'
    printf '%s' "$reviews"       | jq -c '{reviews: .}'
    printf '%s' "$commits"       | jq -c '{commits: .}'
    printf '%s' "$deployments"   | jq -c '{deployments: .}'
    printf '%s' "$workflow_runs" | jq -c '{workflow_runs: .}'
    printf '%s' "$rulesets"      | jq -c '{rulesets: .}'
    printf '%s' "$bypasses"      | jq -c '{bypass_candidates: .}'
    jq -n --argjson count "$FAILED_SECTIONS" --arg names "$FAILED_NAMES" \
      '{failed_sections: $count, failed_section_names: $names}'
  } | jq -s 'add'
fi

if [ "$FAILED_SECTIONS" -gt 0 ]; then
  printf 'audit-trail.sh: %d section(s) could not be read:%s\n' "$FAILED_SECTIONS" "$FAILED_NAMES" >&2
  exit 1
fi
