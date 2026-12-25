# Governance summary

How change is controlled in this repository, and who can override it.

## Change control on `main`

Every change to `main` goes through a pull request. The layers are independent
and all of them apply; a pull request must satisfy the rulesets **and** classic
branch protection.

| Layer                               | What it requires                                                                                                                                                                                                                                                                                                                                                                   |
| ----------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Ruleset `main-protection`           | No deletion or force-push to `main`; pull request with 1 approving review (stale reviews dismissed on push; last-push approval required; extra approval for unattributed changes — a bot/app PR such as Dependabot needs 2 approvals); required checks `verify (24)`, `verify (25)`, `pr-title`, `codeowner-approval`, `branch-name`; Conventional Commit message matching `^(feat | fix | refs | docs  | test   | chore                          | perf | ci)(\(.+\))?: .{1,72}$` |
| Ruleset `hotfix-track`              | No force-push to `hotfix/**` branches; no bypass actors                                                                                                                                                                                                                                                                                                                            |
| Classic branch protection on `main` | Code-owner review required; 1 approving review; push restricted to `team-platform`; admins are not exempt (`enforce_admins: false`)                                                                                                                                                                                                                                                |
| CODEOWNERS                          | `*` → `team-platform`; `/src/domain/` → `team-core`; `/docs/runbooks/` → `team-platform`; `/curriculum/` → `team-web` (last match wins)                                                                                                                                                                                                                                            |
| Required checks                     | `verify` matrix (Node 24/25: format, lint, typecheck, tests, coverage, audit, gitleaks, osv-scanner, semgrep, commitlint), `pr-title` (`[Lab NN] ...`), `codeowner-approval` (an owner who is not the author approved), `branch-name` (`feat                                                                                                                                       | fix | docs | chore | hotfix | lab/<slug>`or`dependabot/...`) |
| Release environments                | `staging` deploys automatically from protected branches; `production` requires approval from `Fiona-hn-mate` and only accepts `main`                                                                                                                                                                                                                                               |
| Documentation                       | Every file under `docs/` carries a `<!-- produced-by: Lab NN — ... -->` footer checked by `check-docs.sh`                                                                                                                                                                                                                                                                          |

## Who can override

- **Ruleset bypass:** only `Fiona-hn-mate` (User id 371764606) on
  `main-protection`, with `bypass_mode: pull_request`. No other user or role is
  listed, and `hotfix-track` has no bypass actors.
- **Classic branch protection:** `enforce_admins: false` means a repository
  administrator can change the protection settings; that is an explicit,
  logged administrative action, not a routine merge path.
- **Production deployment:** only the environment's required reviewer
  (`Fiona-hn-mate`) can approve or reject the waiting job.
- **Rulesets cannot bypass classic protection.** A legitimate emergency merge
  still needs a code-owner approval or an explicit administrative change to
  classic protection, restored immediately afterwards.

## Emergency path

1. Open a `hotfix/<ticket>-<slug>` branch (governed by `hotfix-track`).
2. If the fix must ship before the merge, cut the release from the hotfix
   branch first (`gh release create vX.Y.Z --target hotfix/... --generate-notes`);
   merging can delete the branch.
3. Open the PR to `main`; if normal review is impossible, the designated
   bypass actor merges it and the record shows `merged_by: Fiona-hn-mate` with
   no approving review.
4. Reconcile `main` back into `feat/sprint-2` with a merge PR (never
   cherry-pick), and record the bypass, the reason and the approver in the
   incident note.
5. For a bad release, follow `rollback.md`; for a leaked credential, follow
   `security-incident.md` (rotate first, then remove).

## How to check it

```bash
bash curriculum/scripts/audit-trail.sh                    # text audit trail
bash curriculum/scripts/audit-trail.sh --path src/domain/ # PRs touching a path
bash curriculum/scripts/audit-trail.sh --format json      # one JSON document
bash curriculum/scripts/check-docs.sh                     # provenance footers
gh api repos/$REPO_SLUG/rulesets/30297233                 # live ruleset rules + bypass actors
```

The audit script reconstructs the trail from the GitHub API and exits non-zero
if a section cannot be read. On GitHub Free there is no bypass-events endpoint,
so a bypass is inferred from a merge with no approving review plus a matching
bypass actor; GitHub Enterprise adds the organization audit log, SAML/EMU and
IP allow lists.

<!-- produced-by: Lab 12 — governance-drill -->
