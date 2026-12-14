> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 04

Three levels. Read one, try again, read the next. None of them is the answer.

1. _Level 1 — Where to start:_
   `gh api --method POST repos/$REPO_SLUG/pulls/<n>/comments` needs
   `commit_id`, `path`, `line` and `side`. Get the commit id from
   `gh pr view <n> --repo "$REPO_SLUG" --json headRefOid --jq .headRefOid`.

2. _Level 2 — The specific bit you are stuck on:_
   `gh auth switch --user $TEACHME` changes the active account for every later
   `gh` call. `gh auth switch --user "$GITHUB_USER"` switches back. For one
   command only:
   `GH_TOKEN="$(gh auth token --user $TEACHME)" gh pr review <n> --repo "$REPO_SLUG" --approve`.

3. _Level 3 — The check that will tell you you are done:_ If
   `gh pr review --approve` reports that you cannot approve your own pull
   request, that is the answer to task 6 — you are still signed in as the
   author. Switch accounts.
