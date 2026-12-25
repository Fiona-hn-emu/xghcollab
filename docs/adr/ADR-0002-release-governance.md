# ADR 0002 — Release governance and the audit trail

- **Status:** Accepted
- **Date:** 2026-12-25
- **Lab:** Lab 12

## Context

Audit time: someone asks who changed `src/domain/pricing.ts` in the last 90
days, who reviewed it, whether any merge bypassed a gate, which commits reached
`main`, and which environment approval unblocked each production deployment.
The repository has accumulated several layers of control across the earlier
labs — rulesets, classic branch protection, CODEOWNERS, required status checks,
environments and CODEOWNERS-backed review — so the answers must be reconstructed
from the platform's own records, not from memory or spreadsheets. At the same
time we need one written statement of how change is controlled and who can
override it.

## Decision

We keep the change-control layers below, treat the GitHub API as the system of
record for the audit trail, and answer audit questions from
`curriculum/scripts/audit-trail.sh` (text, `--path <prefix>` and `--format json`
modes, with per-rule attribution for bypass candidates).

### Rulesets in force

| Ruleset                         | Scope                   | Active rules                                                                                                                                                                                                                                                                                                          | Bypass actors                                                    |
| ------------------------------- | ----------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------- |
| `main-protection` (id 30297233) | default branch (`main`) | deletion; non_fast_forward; pull_request (1 required approval, dismiss stale reviews on push, require last-push approval, require extra approval for unattributed changes); required status checks `verify (24)`, `verify (25)`, `pr-title`, `codeowner-approval`, `branch-name`; conventional-commit message pattern | `Fiona-hn-mate` (User id 371764606, `bypass_mode: pull_request`) |
| `hotfix-track` (id 30297289)    | `refs/heads/hotfix/**`  | non_fast_forward                                                                                                                                                                                                                                                                                                      | none                                                             |

`require_extra_approval_for_unattributed_changes` defaults to `true` on the
platform: a pull request opened under a bot/app identity (not attributed to a
person, such as Dependabot) needs one approval more than the configured count,
so it needs two approvals from people with write access.

### Classic branch protection on `main`

- `required_pull_request_reviews.require_code_owner_reviews: true`;
- `required_pull_request_reviews.required_approving_review_count: 1`;
- `restrictions.teams: [team-platform]`;
- `enforce_admins: false`; `required_status_checks: null` (the checks come from
  the `main-protection` ruleset);
- `CODEOWNERS`: `*` → `team-platform`, `/src/domain/` → `team-core`,
  `/docs/runbooks/` → `team-platform`, `/curriculum/` → `team-web` (last match
  wins).

### Environments and releases

- `staging`: deploys automatically from protected branches.
- `production`: requires approval from `Fiona-hn-mate` and accepts only the
  `main` branch (custom branch policy); a job targeting it waits for the
  reviewer before running.
- Releases: `v0.1.0` (target `main`) and `v0.1.1` (target
  `hotfix/42-tax-rounding`).

### Who can override, and the emergency path

- The only bypass actor on `main-protection` is `Fiona-hn-mate` (User 371764606) with `bypass_mode: pull_request`; `hotfix-track` has none.
- Ruleset bypass cannot override classic branch protection. With
  `enforce_admins: false` an administrator can change classic protection, but
  that is a recorded, explicit administrative action — the normal path is an
  approving review.
- **Emergency path:** open a `hotfix/<ticket>-<slug>` branch (governed by
  `hotfix-track`), open a PR to `main` and merge through the bypass actor,
  recording that the merge had no approving review; if the fix must ship before
  the merge, cut the release from the `hotfix/` branch first (merging can delete
  the branch), then reconcile `main` back into `sprint-2` with a merge PR.
  `docs/runbooks/hotfix.md` and `docs/runbooks/rollback.md` are the runbooks.

### Audit answers (90-day window, retrieved 2026-12-25)

**1. Pull requests touching `src/domain/` and who approved each**

| PR  | Title                                                | Approved by   |
| --- | ---------------------------------------------------- | ------------- |
| #21 | `[Lab 09] Reconcile main into sprint branch`         | Fiona-hn-mate |
| #20 | `[Lab 09] Round the tax rate correctly`              | none (bypass) |
| #18 | `[Lab 07] Document the priceOrder calculation order` | Fiona-hn-mate |
| #16 | `[Lab 06] Extend CI into the merge gate`             | Fiona-hn-mate |
| #14 | `[Lab 04] Fix the tax rounding`                      | Fiona-hn-mate |

For `src/domain/pricing.ts` specifically, the change in the window is commit
`d5117c4` (`docs: document the priceOrder calculation order`) from PR #18,
approved by `Fiona-hn-mate`; the file was originally added in the seed commit
`c93da12`.

**2. Merges that bypassed a rule, and who did it**

Only PR #20 (`[Lab 09] Round the tax rate correctly`) is an actual bypass: it
was merged by `Fiona-hn-mate` with **0 approving reviews**. The audit script
attributes it to:

- `main-protection`: `pull_request` rule —
  `required_approving_review_count=1`, `approving_reviews=0`;
- classic branch protection: `required_approving_review_count` (1) and
  `require_code_owner_reviews`;
- merge account matches the ruleset bypass actor: **yes** (User 371764606,
  `Fiona-hn-mate`, `bypass_mode: pull_request`).

The zero-review merges for PR #1 and PR #3 are listed as bypass candidates by
the no-approval heuristic, but no ruleset was in force when they were merged
(2026-12-21/22, before `main-protection` was created on 2026-12-23), so the
per-rule attribution reports no active rule for them.

**3. Commits on `main` and production deployments**

`audit-trail.sh` lists every commit in the window and every deployment with its
environment, creator, ref and creation time. At the time of the audit:

| Deployment id | SHA       | Environment | Status / approval                                                             |
| ------------- | --------- | ----------- | ----------------------------------------------------------------------------- |
| 8813611811    | `79123d3` | production  | `waiting` → `success` after approval by the required reviewer `Fiona-hn-mate` |
| 8813938011    | `79123d3` | production  | `waiting` → `failure` — a manually dispatched deployment that was rejected    |
| 8815726659    | `e9507d3` | production  | `waiting` — the release run after the PR #20 merge, awaiting approval         |

The commits that reached `main` are the merges in the "Merged pull requests"
table; `curriculum/scripts/audit-trail.sh --format json` returns the same data
as one document for machine queries.

## Consequences

- An auditor can answer traceability questions with two API-backed commands
  instead of Slack archaeology; the script fails non-zero when a section
  cannot be read, so a broken token cannot look like an empty history.
- Per-rule attribution is deliberately evidence-based: a merge with no
  approving review is only attributed to rules that were active for the base
  branch at merge time. On the Free plan there is no bypass-events API, so the
  heuristic is "merged without approval + matching bypass actor"; the target
  enterprise has the organisation audit log.
- The bypass actor and the emergency path are documented, but a bypass remains
  visible as a 0-approval merge by `Fiona-hn-mate` and must be recorded in an
  incident/audit note.
- Every document under `docs/` carries a `produced-by` footer checked by
  `curriculum/scripts/check-docs.sh`.

## Alternatives considered

- **A manual audit spreadsheet.** Fast to start, stale immediately, and not
  derived from the system of record.
- **Granting every reviewer bypass rights.** Removes the only record that an
  emergency path was used and makes every rule advisory.
- **Treating every zero-review merge as a bypass.** PR #1/#3 were merged before
  the rulesets existed; claiming they bypassed a rule would be inaccurate, so
  the script checks rule creation time before attributing.

<!-- produced-by: Lab 12 — governance-drill -->
