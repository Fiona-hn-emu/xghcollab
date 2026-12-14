# Lab 12 — Governance and the audit trail

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _Audit time. Someone asks: who changed `src/domain/pricing.ts` in
the last 90 days, who reviewed it, was any gate bypassed, and what was deployed
to production? No spreadsheets. No Slack archaeology. You have an afternoon._

**Estimated time:** 60 minutes
**Prerequisites:** Lab 11

## What you will practise

- **Reconstructing the trail from the API.** Every question the audit asks has
  an answer the platform already holds.
- **Per-rule attribution.** "A rule was bypassed" is not an answer; "this rule
  was bypassed, by this person, at this time" is.
- **Offboarding in the right order.** Teams, then organization, then prove, then
  revoke.
- **Provenance as a machine-checkable property.** Every document says which lab
  produced it, and a script says so.

> **Note.** This lab's verifier reads three files from your **working tree**
> (`docs/adr/ADR-0002-release-governance.md`, `docs/runbooks/offboarding.md`,
> `docs/runbooks/governance-summary.md`), so run it from the repository root.

## Tasks

### 1. Reconstruct

Extend `curriculum/scripts/audit-trail.sh` (seeded in the kit) so it answers the
audit questions from the API:

- Which pull requests touched `src/domain/` in the last 90 days, and who
  approved each?
- Which merges bypassed a rule, and who did it?
- Which commits reached `main`, and which environment approval unblocked each
  production deployment?

The seeded script already applies a `--since` window and can emit JSON. Extend
it: add path filtering (which pull requests touched `src/domain/`), per-rule
attribution (which rule was bypassed, not merely that one was), and a
`--format json` mode that emits one document rather than the text sections
followed by a JSON fragment.

### 2. Answer the audit questions

Paste the answers into `docs/adr/ADR-0002-release-governance.md` alongside the
governance model: which rulesets exist, who can bypass them, and what the
emergency path is.

End with:

```
<!-- produced-by: Lab 12 — governance-drill -->
```

### 3. Offboarding drill — the EMU stand-in

The order matters: remove them from the **teams first**, then from the
organization, then prove the access is gone, and only then revoke the
credential.

```bash
# 1. Capture a token for the teammate, so you can prove access is gone
#    AFTER you remove them but BEFORE you revoke the credential.
TEACH_TOKEN="$(gh auth token --user "$TEACHME")"

# 2. Teams first. Removing the organization membership first leaves the
#    team memberships dangling, and the next DELETE answers 404.
gh api --method DELETE "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"
gh api --method DELETE "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"

# 3. Then the organization membership.
gh api --method DELETE "orgs/$ORG/memberships/$TEACHME"

# 4. Prove the access is gone, using the captured token.
GH_TOKEN="$TEACH_TOKEN" gh api "repos/$REPO_SLUG" --jq .full_name 2>&1 | head -2

# 5. Now revoke the credential.
gh auth logout --user "$TEACHME"

# 6. Re-invite them — the labs need them for a re-run. The org
#    membership alone is not enough: the teammate must be back in the
#    teams too, or the review, the bypass and the code-owner approval
#    all fail on the next run.
gh api --method PUT "orgs/$ORG/memberships/$TEACHME" --jq .state
gh api --method PUT "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"
gh api --method PUT "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"
```

Step 4 is the one that proves it: you cannot "try an action as them" once the
token is gone, so the credential has to outlive the removal — by exactly one
step.

Write `docs/runbooks/offboarding.md`: the checklist a real enterprise runs when
someone leaves. Note that on GHE with EMU, this is _automatic_ on IdP
deprovisioning; without EMU, "they still had access to three repositories" is a
real and common incident.

End with the Lab 12 footer.

### 4. Doc provenance audit

Run:

```bash
bash curriculum/scripts/check-docs.sh
```

Every file under `docs/` must carry a `<!-- produced-by: Lab NN — ... -->`
footer. Fix any that do not, by adding the footer — or, if a document genuinely
has no producing lab, move it out of `docs/`.

### 5. Write the governance summary

One page answering "how is change controlled in this repository, and who can
override it?" Save it as `docs/runbooks/governance-summary.md` and end it with:

```
<!-- produced-by: Lab 12 — governance-drill -->
```

## Success criteria

- `curriculum/scripts/audit-trail.sh` runs and its output contains the Lab 01
  pull request and at least one bypass.
- `docs/adr/ADR-0002-release-governance.md` and `docs/runbooks/offboarding.md`
  exist with correct footers.
- `check-docs.sh` reports zero problems.
- The teammate was removed and re-invited.

## What this solves

_Traceability._ Requirement → code → review → approval → deployment → release
is one query, not a week of archaeology.

## Enterprise reality

GHE adds the org audit log UI, SAML SSO, EMU and IP allow lists. Your script
is the hand-rolled equivalent — which is itself a lesson: enterprises buy the
platform feature to get this reliably.

## Resume point

The commit you started this lab from:

```
e8c31676d8e28522d3cbe71c1e5ea3d7c44be6f6
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
