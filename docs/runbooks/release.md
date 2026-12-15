# Release runbook

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

The 2am version of "how do we ship this".

## What happens when you merge

Merging to `main` builds, tests and packages the service, then deploys it to
**staging** with no human involved. Staging is the automatic path: its
environment names no reviewers, so the job never waits.

```bash
gh api repos/$REPO_SLUG/deployments --jq '.[] | "\(.environment) \(.status)"'
```

## What happens when you want to ship to production

Production is never automatic. Trigger the workflow by hand and choose
`production`:

```bash
gh workflow run release.yml --repo "$REPO_SLUG" -f target=production
```

The job then **stops**, in a state the UI shows as "waiting for approval".
Nothing is deployed until a reviewer accepts the deployment:

```bash
gh api "repos/$REPO_SLUG/actions/runs?status=in_progress" \
  --jq '.workflow_runs[] | "\(.id) \(.display_title)"'
```

The pending deployment is listed here, and it is waiting on a person:

```bash
gh api "repos/$REPO_SLUG/deployments?environment=production" \
  --jq '.[] | "\(.id) \(.status) \(.creator.login)"'
```

Approve it as the teammate — the reviewer named in the environment's
protection rule:

```bash
GH_TOKEN="$(gh auth token --user "$TEACHME")" \
  gh api --method POST "repos/$REPO_SLUG/deployments/<deployment-id>/reviews" \
  -f event=approve -f comment="ship it"
```

## How to refuse a release

If a production deployment is sitting in "waiting for approval" and nobody
asked for it, **reject** it rather than leaving it there:

```bash
GH_TOKEN="$(gh auth token --user "$TEACHME")" \
  gh api --method POST "repos/$REPO_SLUG/deployments/<deployment-id>/reviews" \
  -f event=reject -f comment="not now"
```

A rejected deployment is a recorded decision. A deployment left pending is
not: it is a deployment nobody looked at.

## Who to ask

- **Staging is broken?** The owner of `src/` is `team-core`. Ask there first.
- **Production deployment failed after approval?** The environment's reviewer
  is the teammate account; they can see the run and the deployment's status.
- **You need a deployment branch added?** It is a policy on the environment,
  not a setting in the workflow:

  ```bash
  gh api --method POST "repos/$REPO_SLUG/environments/production/deployment-branch-policies" \
    -f name=main -f type=branch
  ```

## What this runbook is for

The environments are the gate; this document is the memory. When the two
disagree — the gate stops something the runbook says is routine, or the
runbook describes a step the gate would have stopped — the gate is right and
this file is out of date. Fix it in the same pull request that changes the
behaviour.

<!-- produced-by: Lab 08 — release-environments -->
