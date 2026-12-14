> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 09

Three levels. Read one, try again, read the next. None of them is the answer.

1. _Level 1 — Where to start:_ Cut the release from the hotfix branch without
   merging — cut the release **before** you merge the hotfix. Lab 05 turned on
   delete-head-branches-on-merge, so once the pull request merges,
   `hotfix/42-tax-rounding` is gone and there is nothing left to tag.
   `git switch hotfix/42-tax-rounding && gh release create v0.1.1 --target hotfix/42-tax-rounding --generate-notes --repo "$REPO_SLUG"`.

2. _Level 2 — The specific bit you are stuck on:_ To reconcile, open a pull
   request from `main` into your sprint branch. There is no sprint branch yet —
   create one off `main` first, named the way your team names sprint branches
   (`feat/…`, as Lab 01 did), then:
   `gh pr create --repo "$REPO_SLUG" --base <sprint-branch> --head main`.
   The bypass is set on the `main` ruleset, not on the hotfix branch: get the
   ruleset id with
   `gh api repos/$REPO_SLUG/rulesets --jq '.[] | select(.name == "main-protection") | .id'`.

3. _Level 3 — The check that will tell you you are done:_ The hotfix is merged
   by the bypass actor, not by you: you cannot approve your own pull request,
   and the `main` ruleset wants one approving review. Use the teammate's token
   for the merge:
   `GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr merge <n> --repo "$REPO_SLUG" --merge --admin`.
   The `--admin` flag never reaches the server: it only stops the CLI from
   refusing locally. The bypass is granted because the token belongs to a bypass
   actor.
