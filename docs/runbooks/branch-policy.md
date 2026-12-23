# Branch policy

What protects `main`, why the rules exist, who may bypass them, and how to ask
for an exception.

## The rules

The branch policy lives as code in `.github/rulesets/`:

| Ruleset           | Target                      | Rules                                                                                                                                                                                                                                  |
| ----------------- | --------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `main-protection` | the default branch (`main`) | no deletion, no force push, pull request required (1 approving review, approval of the last push, stale reviews dismissed on push, all review threads resolved), required checks `verify` and `pr-title`, Conventional Commit messages |
| `hotfix-track`    | `refs/heads/hotfix/**`      | no force push                                                                                                                                                                                                                          |

Rulesets aggregate: when more than one applies to a branch, the most restrictive
rule wins, and a looser ruleset can never relax a stricter one. `hotfix-track`
governs pushes to hotfix branches and pull requests into them; it does not
weaken the rules on `main`.

Classic branch protection adds one thing rulesets cannot express: only the
`team-platform` team may push to `main`.

## Why these rules exist

- Nobody pushes directly to `main`. Every change arrives through a reviewed
  pull request with green checks and Conventional Commit messages.
- Force pushes and deletion of `main` are blocked, so history cannot be
  rewritten or lost by accident.
- The policy is a JSON file in the repository: changes to it are reviewed like
  any other change, and the same file can be applied to other repositories with
  `curriculum/scripts/apply-rulesets.sh`.

## Merging

A pull request can merge only when it has an approving review from someone
other than the author, every review thread is resolved, and the required
checks (`verify`, `pr-title`) pass. Pushing new commits dismisses stale
approvals, so the last push must be approved again.

## Who may bypass the gate

- The `main-protection` ruleset has an explicit `bypass_actors` entry for the
  account `Fiona-hn-mate` with `bypass_mode: pull_request`, so it can merge an
  urgent pull request without waiting for the normal gate.
- Rulesets apply to administrators too: `gh pr merge --admin` does not bypass
  them on its own. Only actors listed in `bypass_actors` are exempt. Classic
  branch protection is different: an administrator can bypass it with
  `--admin`.
- Every bypass is recorded in the audit trail (Lab 12 shows where to find it).
  A bypass is for a production emergency only, never for convenience.

## How to request an exception

1. Open an issue describing the change and why the normal review path cannot
   wait (for example an outage), naming the commit or pull request.
2. Ask the organization owner or `team-platform` to authorise it.
3. For an emergency, the existing bypass actor merges the pull request and the
   bypass is recorded. For anything longer-lived, change the `bypass_actors`
   list in `.github/rulesets/main.json` through a reviewed pull request and
   remove the actor once the incident is over.

<!-- produced-by: Lab 05 — branch-rules -->
