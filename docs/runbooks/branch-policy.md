# Branch policy

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

The rules that govern `main` and the hotfix track, why they exist, who may
bypass them, and how to ask for an exception.

## The rules

### `main-protection` — the default branch

A **ruleset**, versioned as code in `.github/rulesets/main.json` and applied
with `gh api --method POST repos/$REPO_SLUG/rulesets --input …`. Five rules:

| Rule                     | What it does                                                                                |
| ------------------------ | ------------------------------------------------------------------------------------------- |
| `deletion`               | the branch cannot be deleted                                                                |
| `non_fast_forward`       | the branch cannot be force-pushed, so a published commit is published forever               |
| `pull_request`           | one approving review, from someone who is not the author, with every review thread resolved |
| `required_status_checks` | `verify` and `pr-title` must both pass                                                      |
| `commit_message_pattern` | the commit message must be a conventional commit                                            |

Each of those exists because of something that goes wrong without it:

- **`deletion`** — a deleted default branch is a repository that answers
  404 to everyone, and the way back is a support ticket.
- **`non_fast_forward`** — a force-push to `main` silently removes commits
  that other people have already pulled. The history stops being a record
  of what happened, which is the one thing a repository's history is for.
- **`pull_request`** — the review is the point of the whole exercise. The
  `require_last_push_approval` flag matters: without it, an author can push
  a change after the approval and keep the approval, so the reviewer
  approved a commit that is no longer the commit being merged.
- **`required_status_checks`** — a merge that skips CI is a merge whose
  failures are found later, in production, by a customer.
- **`commit_message_pattern`** — the commit message is the only place the
  _why_ is recorded. A machine-readable prefix (`feat:`, `fix:`, `docs:`)
  is what makes a history readable by a tool and by a human six months
  later.

### `hotfix-track` — the hotfix branches

A **second** ruleset, targeting `hotfix/**`, with a single rule:
`non_fast_forward`. It exists so that a hotfix branch gets the same
immutability guarantee as `main` without inheriting the whole review
burden.

**It does not make merging to `main` easier.** Rulesets have no priority:
every applicable rule aggregates, and **the most restrictive one wins**. A
looser ruleset can never relax a stricter one. A pull request from
`hotfix/x` into `main` is governed by `main-protection` exactly as any
other pull request is. This is the trap Lab 09 opens, and the reason the
aggregation rule is worth reading twice.

### Push restrictions — branch protection on `main`

Rulesets cannot express "only these actors may push", so the push
restriction is classic **branch protection**:

```json
{ "restrictions": { "users": [], "teams": ["team-platform"], "apps": [] } }
```

Only `team-platform` may push to `main` directly. Everyone else goes
through a pull request.

This works because the repository is owned by an **organization** on the
Free plan. A personal-account repository on the Free plan cannot restrict
pushes at all — the org transfer in Lab 00 is what unlocked it.

## Who may bypass the gate

The `main-protection` ruleset has one bypass actor: **`team-core`**.

The important detail is what a bypass actor _can_ be. GitHub accepts a
repository role, an organization admin, a **team**, or an app. **It does
not accept an individual user.** So the way to give one person a bypass is
to give it to the team they are in, and to keep the team small enough that
"the team can bypass" is still a meaningful statement.

Two things follow, and both are worth knowing:

- **A ruleset applies to administrators too.** There is no admin bypass on
  a ruleset — `gh pr merge --admin` is rejected on a ruleset-governed
  repository. Classic branch protection has an "include administrators"
  toggle, and with it on, `--admin` _would_ merge anyway, and the bypass
  would be recorded in the audit log. A ruleset removes the toggle and
  leaves only the bypass list.
- **Every bypass is recorded.** The audit log says who bypassed what and
  when. Lab 12 reads it.

## How to request an exception

1. Say what you need and why, on the pull request, so the decision is in
   the place people will look for it.
2. The owner adds the acting **team** to the ruleset's `bypass_actors`, or
   widens the rule for the branch you need. Not the individual.
3. The change is temporary and reviewed with the next change to the
   ruleset. A bypass list that grows silently is not a bypass list; it is
   the gate turned off.

<!-- produced-by: Lab 05 — branch-rules -->
