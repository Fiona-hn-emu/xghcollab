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

# 6. The CSV flaw is fixed on main
export_content="$(api "repos/${REPO_SLUG}/contents/src/application/exportReport.ts?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
if printf '%s' "$export_content" | grep -q "csvCell"; then
  ok "the CSV export quotes and neutralises cells"
else
  bad "the CSV export quotes and neutralises cells" "a csvCell helper" "(not found on main)"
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
