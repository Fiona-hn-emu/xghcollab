# Lab 09 — The hotfix path

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _It is 23:40. Production is throwing errors. `main` is mid-sprint
and not releasable. Fix it now — without pretending the emergency didn't happen,
and without tearing down governance for everyone else._

**Estimated time:** 60 minutes
**Prerequisites:** Lab 08

## What you will practise

- **Predicting what the rules will do, before you check.** The aggregation rule
  from Lab 05 stops being trivia the moment it costs you an incident.
- **The bypass list as an accountable mechanism.** Emergency access that is
  recorded is different from emergency access that is not.
- **Two real answers, and their costs.** Merge the hotfix, or ship from the
  hotfix branch and reconcile later.
- **Why a merge queue is not a hotfix mechanism.**

> **Note.** This lab's verifier reads two files from your **working tree**
> (`docs/runbooks/hotfix.md` and `docs/runbooks/rollback.md`), so run it from
> the repository root.

## Tasks

### 1. Predict first

Before touching anything: there is a ruleset on `main` (1 approval + status
checks) and a looser ruleset on `hotfix/**`. The on-call engineer opens a pull
request from `hotfix/42-tax-rounding` → `main`.

**Will the looser ruleset apply?** Write the answer down before you check.

> It will not. A ruleset targeting `hotfix/**` governs pushes to the hotfix
> branch and PRs **into** hotfix branches. It does not relax the rules on
> `main`. Rulesets have no priority: all applicable rules aggregate and **the
> most restrictive wins**. A looser ruleset can never relax a stricter one.
> Lab 05 step 5 already showed this. Now it costs you an incident.

### 2. Use the mechanism that actually works — the bypass list

The `main` ruleset's bypass list already contains `$TEACHME` from Lab 05 —
check it with `gh api repos/$REPO_SLUG/rulesets/<id> --jq '.bypass_actors'`.

Create the branch `hotfix/42-tax-rounding` off `main`, commit the fix on it,
push it and open the pull request against `main`. Title it
`[Lab 09] Round the tax rate correctly` — the `pr-title` check on `main`
rejects anything else.

Because you cannot approve your own pull request, and the `main` ruleset wants
one approving review, the hotfix is merged **as the teammate**, who is a bypass
actor:

```bash
GH_TOKEN="$(gh auth token --user "$TEACHME")" \
  gh pr merge <n> --repo "$REPO_SLUG" --merge --admin
```

`--admin` never reaches the server: it only tells the CLI not to refuse locally
on a blocked pull request. The server decides, and it decides because the token
belongs to a bypass actor.

**Every bypass is recorded** — find yours in the audit trail in Lab 12. That
record is the difference between "we shipped fast" and "we shipped fast, and
anyone can prove exactly who authorised it".

### 3. Or don't merge to `main` at all

The other real answer: ship the fix from the hotfix branch _without_ merging
into `main` — cut a release from the hotfix branch, deploy it, and let `main`
catch up later. Implement this path and compare it to step 2. Which would your
team prefer, and what does each cost?

**Cut the release before you merge, not after.** Lab 05 turned on
delete-head-branches-on-merge, so the moment the hotfix pull request merges,
`hotfix/42-tax-rounding` is gone and there is nothing left to tag. The lab asks
for _both_ paths — the bypass merge from step 2 **and** the release cut from the
hotfix branch — because the audit trail in Lab 12 can only show a bypass if the
merge actually happened.

### 4. Reconcile

The sprint branch now lacks the fix. Open a pull request `main` → your sprint
branch (or cherry-pick) and land it _after_ the sprint work is done. Explain
why cherry-picking during an active sprint causes conflicts, and what the
ordering rule is.

If there is no sprint branch yet, create one off `main` first and name it the
way your team names sprint branches — `feat/…`, as Lab 01 did.

This pull request is a **synchronisation, not a change**: its head is the
default branch, and Lab 07's branch-name job does not run on it — the
convention is about branches that carry work. If the job is red here, it is
judging the wrong population, and the fix is to scope it, not to rename
anything.

### 5. Produce the artifacts

Write `docs/runbooks/hotfix.md` and `docs/runbooks/rollback.md`. The hotfix
runbook must answer: who may authorise a bypass, how is that authorisation
recorded, and what is the reconciliation step.

Both carry the provenance footer:

```
<!-- produced-by: Lab 09 — hotfix-path -->
```

### 6. Contrast with the modern answer

Merge queue (Team/Enterprise) exists precisely to make "main moved underneath
my PR" safe — it re-tests each PR against the current `main` before merging.
Read what it would and would not have solved here, and why it is not itself a
hotfix mechanism.

Note that the API surface for it is present in the CLI; **the plan, not the
API, is the gate**.

## Success criteria

- A merged pull request from a `hotfix/` branch exists.
- A release exists whose tag was cut from the hotfix branch.
- Both runbooks exist with correct footers.

## What this solves

_Enforceability without paralysis._ Emergency and routine changes each follow
their own track; governance is fast where it must be fast and strict where it
must be strict.

## Enterprise reality

GHE adds the **merge queue** — which re-tests each pull request against the
current `main` before merging it — and that is the modern answer to the class
of problem this lab dramatises. It is not, however, a hotfix mechanism: a merge
queue makes a _routine_ merge safe when the target branch moves underneath it.
It does not give you a way to ship at 23:40 something `main` cannot accept
yet.

On GHE a bypass is also a first-class audit event rather than something you
reconstruct afterwards, so "who authorised this?" is a query against the org
audit log. That is the difference Lab 12 goes and builds by hand.

## Resume point

The commit you started this lab from:

```
5106e338ef4b8e99080c78e6871cc6bed981a627
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
