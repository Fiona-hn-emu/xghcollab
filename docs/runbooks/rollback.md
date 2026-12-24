# Rollback runbook

What to do when a release is bad. The goal is to restore a known-good state
quickly while keeping the history and the audit trail intact.

## Ground rules

- **Do not rewrite history.** Never force-push `main`, delete `main`, or move
  an existing release tag. The non-fast-forward and deletion rules exist for
  this reason, and the audit trail depends on the history staying intact.
- **Do not silently delete evidence.** Keep the failed release and its
  deployment record; mark it as bad in the incident notes.
- Every production deployment still goes through the `production` environment
  gate and is recorded in the deployment history.

## Steps

1. **Stop the bleeding.** If a production deployment is waiting for approval,
   reject it rather than approving it (pending deployments API or the
   **Review deployments** box on the run):

   ```bash
   GH_TOKEN="$(gh auth token --user "$TEACHME")" gh api --method POST \
     repos/$REPO_SLUG/actions/runs/<run-id>/pending_deployments \
     -F 'environment_ids[]=<production-env-id>' -f state=rejected -f comment="Blocked by rollback"
   ```

2. **Identify the bad change.** Find the merge commit, the release tag
   (`gh release list --repo "$REPO_SLUG"`) and the production deployment
   (`gh api repos/$REPO_SLUG/deployments?environment=production`).
3. **Restore a known-good state.** Prefer the normal path:
   - Open a revert pull request for the offending change (`git revert <commit>`)
     and let it go through the reviewed/checked merge gate.
   - Or, for an urgent fix, follow the hotfix runbook
     (`docs/runbooks/hotfix.md`) and ship the corrected commit through the
     accountable bypass mechanism.
   - The previous good release (for example `v0.1.0` when `v0.1.1` is bad)
     documents the last known-good build; do not delete or re-point its tag.
4. **Deploy and verify.** The Release workflow deploys the corrected `main`
   commit to **staging** automatically; approve the **production** deployment
   only after verifying the fix. Check the deployment history and smoke-test
   production.
5. **Close the loop.** Record the incident: what broke, which release was
   affected, who approved or rejected any bypass, and the follow-up actions.
   The audit trail reconstructs the evidence; the postmortem records what the
   evidence does not say.

## Quick reference

| Task                          | Command / place                                                                          |
| ----------------------------- | ---------------------------------------------------------------------------------------- |
| List releases and tags        | `gh release list --repo "$REPO_SLUG"`                                                    |
| Production deployment history | `gh api "repos/$REPO_SLUG/deployments?environment=production"`                           |
| Reject a pending deployment   | `POST /repos/$REPO_SLUG/actions/runs/<run-id>/pending_deployments` with `state=rejected` |
| Revert the change             | open a pull request that reverts the offending merge commit                              |
| Emergency fix path            | `docs/runbooks/hotfix.md`                                                                |

<!-- produced-by: Lab 09 — hotfix-path -->
