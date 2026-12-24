# Release runbook

How a change reaches staging and production, and what the approval gate means
for the person on call.

## The pipeline

`.github/workflows/release.yml` runs on every push to `main` (and can be
started by hand with `gh workflow run release.yml --repo "$REPO_SLUG"`):

1. **build** — installs dependencies, runs `pnpm verify`, builds the package
   with `pnpm build`, tars `dist/` into `orders-api.tgz` and uploads it as a
   workflow artifact.
2. **deploy-staging** — downloads the artifact and deploys it to **staging**
   automatically. The `staging` environment accepts deployments from protected
   branches, and `main` is protected.
3. **deploy-production** — downloads the artifact and targets the
   **production** environment. The job **pauses** in the `waiting` state until
   a required reviewer approves the deployment. Production only accepts
   deployments from the `main` branch (custom branch policy).

## Environments as gates

| Environment  | Protection                                                                | Branch policy                     |
| ------------ | ------------------------------------------------------------------------- | --------------------------------- |
| `staging`    | no required reviewers — deploys automatically                             | protected branches                |
| `production` | required reviewer `Fiona-hn-mate`; a human must approve before it can run | custom branch policy: `main` only |

The environment is more than a folder: it carries its own protection rules,
branch policy and deployment history. Every job with an `environment:` key
creates a deployment record that can be queried later:

```bash
gh api repos/$REPO_SLUG/environments --jq '.environments[].name'
gh api repos/$REPO_SLUG/environments/production --jq '.protection_rules'
gh api repos/$REPO_SLUG/deployments --jq '.[] | {environment, created_at}'
```

## Approving or rejecting a production deploy

When the production job enters `waiting`, it shows as a pending deployment on
the workflow run (and as a deployment with no successful status). The required
reviewer approves it as themselves (for this repository, the teammate account
`Fiona-hn-mate`):

- In the GitHub UI: **Actions → the run → Review deployments → Approve**.
- Via the API: list the pending deployments for the run and submit `approved`
  or `rejected`:

  ```bash
  gh api repos/$REPO_SLUG/actions/runs/<run-id>/pending_deployments
  GH_TOKEN="$(gh auth token --user "$TEACHME")" gh api --method POST \
    repos/$REPO_SLUG/actions/runs/<run-id>/pending_deployments \
    -F 'environment_ids[]=<environment-id>' -f state=approved -f comment="Looks good"
  ```

For an unintended deploy, **reject** it in the same way (`state=rejected`) — a
rejected deployment is recorded, not silently dropped. This is the "no
accidental release" lesson: production never ships without a human saying yes.

## Cutting a GitHub Release

After the production deployment succeeds, publish a release for the same
commit:

```bash
gh release create v0.1.0 --generate-notes --title "v0.1.0" --repo "$REPO_SLUG"
gh release list --repo "$REPO_SLUG"
```

## If a release is bad

Do not force-push or delete the release commit. Follow the rollback runbook
(`docs/runbooks/rollback.md`) and, for an urgent fix, the hotfix runbook
(`docs/runbooks/hotfix.md`).

<!-- produced-by: Lab 08 — release-environments -->
