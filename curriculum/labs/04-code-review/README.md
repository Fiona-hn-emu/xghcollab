# Lab 04 — Code review, both sides

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _You merged Lab 01's pull request. Open the follow-up PR, review it
properly — then take the other seat and review theirs._

**Estimated time:** 60 minutes
**Prerequisites:** Lab 03

## What you will practise

- **Reviewing as a state machine, not a favour.** "Request changes" is a
  blocking state with an obligation attached, not a stronger word for "no".
- **Commenting on the line, not the person.** An inline comment is attached to
  code that can change; a message to a human is attached to a moment.
- **Both seats.** You cannot learn what a review gate feels like from one
  side of it.
- **Knowing where the escape hatch is — and what it costs.**

## Tasks

### 1. Open a follow-up pull request

Lab 01 merged its pull request, so that PR is closed and can no longer be
reviewed or merged — `gh pr review` and `gh pr merge` both refuse it
("Pull request is not open"). Push the follow-up commit onto the **Lab 01
branch** (`feat/42-export-report`) and open a **new** pull request from it.
This is the PR you will review:

```bash
gh pr create --repo "$REPO_SLUG" --base main --head feat/42-export-report \
  --title "[Lab 04] Fix the tax rounding"
```

### 2. You are the author

The follow-up commit introduces a tax-rounding bug: change `Math.round(...)` to
`Math.floor(...)` in `src/domain/tax.ts`. Push it to `feat/42-export-report`
before you open the PR above.

### 3. You are the reviewer

Switch accounts:

```bash
gh auth switch --user $TEACHME
```

or run the single command as the teammate with
`GH_TOKEN="$(gh auth token --user $TEACHME)"`.

Read the diff:

```bash
gh pr diff --repo "$REPO_SLUG"
gh pr view <n> --repo "$REPO_SLUG"
```

Leave an **inline review comment on the exact line** — the web UI, or:

```bash
gh api --method POST repos/$REPO_SLUG/pulls/<n>/comments \
  -f body=... -f commit_id=... -f path=src/domain/tax.ts -f line=<n> -F side=RIGHT
```

Then submit a review:

```bash
gh pr review <n> --repo "$REPO_SLUG" --request-changes --body "..."
```

### 4. The author responds

Switch back. Reply in the thread. Push a fix commit that restores correct
rounding, and add a test that fails without the fix.

### 5. The reviewer approves

```bash
gh pr review <n> --repo "$REPO_SLUG" --approve
gh pr merge <n> --repo "$REPO_SLUG"
```

Watch the merge button transition. The button's state is the review state, and
it is the clearest feedback loop in the whole platform.

### 6. Learn the rule

Try `gh pr review <n> --repo "$REPO_SLUG" --approve` as the author. GitHub
rejects it. Read the error and explain, in one sentence, why the platform
enforces this and what it implies for a team of one.

### 7. Learn the escape hatch

On the **classic branch protection** Lab 00 set up,
`gh pr merge <n> --repo "$REPO_SLUG" --admin` is **allowed**, and the bypass is
recorded — you will hunt for it in Lab 12.

Remember the difference Lab 05 shows you: once the classic protection is
replaced by a _ruleset_, the same command is **rejected**, because a ruleset
applies to administrators too, and the only exemptions are the actors listed
in `bypass_actors`.

Use this on a throwaway PR, not on the Lab 04 PR.

### 8. Produce the artifact

Write `docs/runbooks/review-policy.md`: who reviews what, what "request
changes" obliges the author to do, and who may bypass the gate.

End with the provenance footer:

```
<!-- produced-by: Lab 04 — code-review -->
```

Then commit it and push it to `main` — the verifier reads it from GitHub, not
from your working tree.

## Success criteria

- A merged PR exists with at least one `CHANGES_REQUESTED` review followed by
  an `APPROVED` review from the teammate.
- `docs/runbooks/review-policy.md` is on `main` with a correct footer.

## What this solves

_Enforceability._ Review becomes a gate with a state machine, not a favour
someone waves through because they are senior or in a hurry.

## Enterprise reality

GHE adds required reviewers per path, dismiss-stale-reviews-on-push, and a
**merge queue** that re-tests each PR against the current `main` before
merging it. The merge queue is the most important Enterprise-only feature
here: it fixes "the PR was green when it was opened, but `main` moved
underneath it."

## Resume point

The commit you started this lab from:

```
c25b83adfd5edcf520be1851adf90fa89e91b303
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
