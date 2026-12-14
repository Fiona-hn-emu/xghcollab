> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 01

Three levels. Read one, try again, read the next. None of them is the answer.

## Level 1 — Where to start

Start with `gh issue list --repo "$REPO_SLUG" --label enhancement`. The template
fields are the acceptance criteria — write them before you write code.

## Level 2 — The specific bit you are stuck on

The pull request must be titled `[Lab 01] Export order report as CSV` or the
`pr-title` check fails and you will not be able to merge.

```bash
gh pr create --repo "$REPO_SLUG" --title ... --body-file ...
```

## Level 3 — The check that will tell you you are done

```bash
gh issue view <n> --repo "$REPO_SLUG" --json state,closedByPullRequestsReferences
```

shows you exactly which pull request closed the issue.
