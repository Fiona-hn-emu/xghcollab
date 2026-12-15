#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. Push protection is on
push_prot="$(api "repos/${REPO_SLUG}" --jq '.security_and_analysis.secret_scanning_push_protection.status')"
check "secret-scanning push protection is enabled" "enabled" "$push_prot"

# 2. The CodeQL workflow exists on main. There is no security.yml: the
#    osv-scanner, gitleaks and semgrep steps live in ci.yml (see check 3).
for wf in codeql; do
  exists="$(api "repos/${REPO_SLUG}/contents/.github/workflows/${wf}.yml?ref=main" --jq '.sha' 2>/dev/null)"
  if [ -n "$exists" ]; then
    ok ".github/workflows/${wf}.yml exists on main"
  else
    bad ".github/workflows/${wf}.yml exists on main" "the file" "(not found)"
  fi
done

# 3. CI scans for secrets and dependencies
ci_content="$(api "repos/${REPO_SLUG}/contents/.github/workflows/ci.yml?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
check_contains "CI contains an osv-scanner step" "osv-scanner" "$ci_content"
check_contains "CI contains a gitleaks step" "gitleaks" "$ci_content"
check_contains "CI contains a semgrep step" "semgrep" "$ci_content"

# 4. A semgrep rule file exists on main
semgrep_rules="$(api "repos/${REPO_SLUG}/contents/.semgrep?ref=main" --jq '.[].name' 2>/dev/null)"
if printf '%s' "$semgrep_rules" | grep -qE '\.ya?ml$'; then
  ok "a .semgrep rule file exists on main"
else
  bad "a .semgrep rule file exists on main" ".semgrep/*.yml on main" "(none found)"
fi

# 5. A Dependabot PR was merged
dependabot="$(api "repos/${REPO_SLUG}/pulls?state=closed&per_page=100" \
  | jq -r '.[] | select(.merged_at != null) | select(.user.login | test("dependabot")) | .number' | head -1)"
if [ -n "$dependabot" ]; then
  ok "a Dependabot pull request was merged (#${dependabot})"
else
  bad "a Dependabot pull request was merged" "one merged PR" "(none found)"
fi

# 6. The CSV flaw is fixed on main, and a test covers it.
#
# Four separate checks, because the lab's success criteria name four things:
# the helper exists, the code calls it, it neutralises every character that
# makes a spreadsheet treat a cell as a formula, and a test covers the fix.
# Grepping for the word "csvCell" alone passed on a file that declared the
# helper, never called it, and neutralised nothing.
export_content="$(api "repos/${REPO_SLUG}/contents/src/application/exportReport.ts?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"

if printf '%s' "$export_content" | grep -qE "csvCell"; then
  ok "the CSV export defines a csvCell helper"
else
  bad "the CSV export defines a csvCell helper" "a csvCell helper" "(not found on main)"
fi

# Declared is not the same as used.
csvcell_refs="$(printf '%s' "$export_content" | grep -oE "csvCell" | grep -c . || true)"
if [ "${csvcell_refs:-0}" -ge 2 ]; then
  ok "the CSV export calls csvCell"
else
  bad "the CSV export calls csvCell" "a call site as well as the declaration" "(found ${csvcell_refs:-0} reference(s))"
fi

# The helper must guard every character that makes a spreadsheet treat a cell
# as a formula: =, +, - and @. The lab offers one implementation; another is
# fine as long as the character classes cover all four.
guard_eq=0; guard_plus=0; guard_dash=0; guard_at=0
while IFS= read -r cls; do
  [ -z "$cls" ] && continue
  case "$cls" in *'='*) guard_eq=1 ;; esac
  case "$cls" in *'+'*) guard_plus=1 ;; esac
  case "$cls" in *'-'*) guard_dash=1 ;; esac
  case "$cls" in *'@'*) guard_at=1 ;; esac
done <<EOF
$(printf '%s' "$export_content" | grep -oE '\[[^]]+\]' || true)
EOF
if [ "$guard_eq" -eq 1 ] && [ "$guard_plus" -eq 1 ] && [ "$guard_dash" -eq 1 ] && [ "$guard_at" -eq 1 ]; then
  ok "the CSV export neutralises =, +, - and @"
else
  bad "the CSV export neutralises =, +, - and @" "character classes covering =, +, - and @" "(none found on main)"
fi

# "A fix without a test is half a fix" - the lab says it, so check it. The
# seeded test file holds two cases; the instructed case makes three.
test_content="$(api "repos/${REPO_SLUG}/contents/src/application/exportReport.test.ts?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
it_count="$(printf '%s' "$test_content" | grep -oE "\b(it|test)\(" | grep -c . || true)"
if [ "${it_count:-0}" -ge 3 ] && printf '%s' "$test_content" | grep -qE "csvCell|=cmd|Acme, Inc"; then
  ok "a test covers the CSV-injection fix"
else
  bad "a test covers the CSV-injection fix" "a third case in exportReport.test.ts, using csvCell or the =cmd payload" "(found ${it_count:-0} case(s))"
fi

# 7. The incident runbook exists
inc="docs/runbooks/security-incident.md"
if [ -f "$inc" ]; then
  ok "docs/runbooks/security-incident.md exists"
  if grep -qE '^<!-- produced-by: Lab 11 — supply-chain-security -->$' "$inc"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 11 — supply-chain-security -->" "(missing)"
  fi
else
  bad "docs/runbooks/security-incident.md exists" "the file" "(missing)"
fi

finish "Lab 11"
