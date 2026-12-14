> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 08

Three levels. Read one, try again, read the next. None of them is the answer.

1. _Level 1 — Where to start:_
   `gh api repos/$REPO_SLUG/environments --jq '.environments[].name'` lists
   them. To see the protection:
   `gh api repos/$REPO_SLUG/environments/production --jq '.protection_rules'`.

2. _Level 2 — The specific bit you are stuck on:_ A workflow that targets an
   environment with required reviewers will sit in `waiting` state. Look at the
   run: `gh run list --workflow release.yml`.

3. _Level 3 — The check that will tell you you are done:_ The pending
   deployment shows up as a deployment with no `success` status until the
   reviewer approves:
   `gh api repos/$REPO_SLUG/deployments --jq '.[] | {environment,statuses_url}'`.
