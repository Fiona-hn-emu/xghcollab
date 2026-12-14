> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 02

Three levels. Read one, try again, read the next. None of them is the answer.

## Level 1 — Where to start

```bash
gh api --method PATCH repos/$REPO_SLUG -F has_discussions=true
```

Then refresh the Issues tab; the Discussions tab appears next to Issues.

## Level 2 — The specific bit you are stuck on

A milestone is created with:

```bash
gh api --method POST repos/$REPO_SLUG/milestones -f title=v1.4 -f due_on=2026-12-31
```

Attach with `-f issue_numbers[]=1`.

## Level 3 — The check that will tell you you are done

```bash
gh issue list --repo "$REPO_SLUG" --label 'needs-repro' --state open
```

finds the triage queue. `gh issue edit <n> --repo "$REPO_SLUG" --add-label 'P1'`
adds a label.
