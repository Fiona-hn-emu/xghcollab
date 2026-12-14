> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 08

Three levels. Read one, try again, read the next. None of them is the answer.

## Level 1 — Where to start

`gh api repos/$REPO_SLUG/environments --jq '.environments[].name'` lists them.
To see the protection:

```bash
gh api repos/$REPO_SLUG/environments/production --jq '.protection_rules'
```

## Level 2 — The specific bit you are stuck on

A workflow that targets an environment with required reviewers will sit in
`waiting` state. Look at the run: `gh run list --workflow release.yml`.

## Level 3 — The check that will tell you you are done

The pending deployment shows up as a deployment with no `success` status until
the reviewer approves:

```bash
gh api repos/$REPO_SLUG/deployments --jq '.[] | {environment,statuses_url}'
```
