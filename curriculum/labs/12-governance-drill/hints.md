> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 12

Three levels. Read one, try again, read the next. None of them is the answer.

1. _Level 1 — Where to start:_ For path filtering, ask the API for the files
   each pull request touched:
   `gh api repos/$REPO_SLUG/pulls/<n>/files --jq '.[].filename'`
   and filter for `src/domain/`.

2. _Level 2 — The specific bit you are stuck on:_ A bypass is visible as a
   merge performed with `--admin`. The API's `merged_by` field plus the absence
   of an approving review is the signal.

3. _Level 3 — The check that will tell you you are done:_
   `gh api orgs/$ORG/memberships/$TEACHME --method DELETE` removes the org
   membership. Team membership is a separate endpoint.
