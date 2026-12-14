#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. The audit script runs. Its output is captured, not discarded: the
#    assertions below read it, and `set -u` would abort on an unset
#    `$audit_out` before any of them ran.
audit_out="$(bash curriculum/scripts/audit-trail.sh 2>/dev/null)"
audit_rc=$?
if [ "$audit_rc" -eq 0 ]; then
  ok "curriculum/scripts/audit-trail.sh runs"
else
  bad "curriculum/scripts/audit-trail.sh runs" "exit 0" "non-zero exit"
fi

# 2. Its output contains what the success criteria demand: the Lab 01 pull
#    request, and at least one merge that bypassed a rule. The seeded
#    script's section headings ("Rulesets in force", "Deployments", "Rule
#    bypass candidates") print unconditionally, so they prove nothing.
if printf '%s' "$audit_out" | grep -qF '[Lab 01]'; then
  ok "the audit trail lists the Lab 01 pull request"
else
  bad "the audit trail lists the Lab 01 pull request" "the Lab 01 PR" "(not found)"
fi
bypass_count="$(printf '%s' "$audit_out" | grep -cE 'approving review\(s\)$' || true)"
if [ "${bypass_count:-0}" -ge 1 ]; then
  ok "the audit trail lists at least one rule bypass (${bypass_count})"
else
  bad "the audit trail lists at least one rule bypass" ">= 1" "${bypass_count:-0}"
fi

# 3. The ADR and the runbooks exist
for p in docs/adr/ADR-0002-release-governance.md docs/runbooks/offboarding.md docs/runbooks/governance-summary.md; do
  if [ -f "$p" ]; then
    ok "${p} exists"
    if grep -qE '^<!-- produced-by: Lab 12 — governance-drill -->$' "$p"; then
      ok "${p} has a provenance footer"
    else
      bad "${p} has a provenance footer" "<!-- produced-by: Lab 12 — governance-drill -->" "(missing)"
    fi
  else
    bad "${p} exists" "$p" "(missing)"
  fi
done

# 4. Every doc has a provenance footer
if bash curriculum/scripts/check-docs.sh >/dev/null 2>&1; then
  ok "every file under docs/ has a valid provenance footer"
else
  bad "every file under docs/ has a valid provenance footer" "0 problems" "$(bash curriculum/scripts/check-docs.sh 2>&1 | tail -1)"
fi

# 5. The teammate is back in the organization (removed then re-invited)
# GET /orgs/{org}/memberships/{username} returns the membership object, so
# .state is readable ("active" or "pending"). The /members LIST endpoint
# cannot be used here: it omits pending invitees, and a re-invited member
# stays "pending" until they accept the invitation - so a learner who did
# the drill perfectly would still be reported as "not a member".
member_state=""
for org in "$ORG" "$ORG_LOGIN"; do
  state="$(api "orgs/${org}/memberships/${TEACHME}" --jq '.state // ""' 2>/dev/null)"
  case "$state" in
    active|pending) member_state="$state"; break ;;
  esac
done
case "$member_state" in
  active|pending) ok "teammate ${TEACHME} has an org membership again (${member_state})" ;;
  *)             bad "teammate ${TEACHME} has an org membership again" "active or pending" "${member_state:-none}" ;;
esac

finish "Lab 12"
