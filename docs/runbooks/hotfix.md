# Hotfix runbook

How to ship an urgent production fix when `main` is mid-sprint and not
releasable — without hiding the emergency and without tearing down governance
for everyone else.

## Before you start: what the rules will do

- The ruleset that targets `hotfix/**` (`hotfix-track`) only governs pushes to
  the hotfix branch and pull requests **into** hotfix branches. It does **not**
  relax the rules on `main`.
- Rulesets aggregate: all applicable rulesets apply, and the most restrictive
  one wins. A pull request `hotfix/... → main` is subject to `main-protection`:
  required status checks, an approving review, resolved threads, Conventional
  Commit messages.
- Two legitimate paths exist:
  1. merge the hotfix into `main` through the accountable bypass mechanism;
  2. ship a release directly from the hotfix branch and reconcile `main` later.

## Path A — release from the hotfix branch, then merge via bypass

1. Branch off `main` with a `hotfix/` name, fix the bug, add a test and open a
   pull request against `main` titled `[Lab NN] ...`.
2. **Cut the release before merging.** Head branches are deleted on merge
   (`delete_branch_on_merge=true`), so the hotfix branch is gone once the pull
   request merges:

   ```bash
   gh release create vX.Y.Z --target hotfix/<name> --generate-notes --title "vX.Y.Z" --repo "$REPO_SLUG"
   ```

   The tag records that this release came from the hotfix branch, not `main`.

3. Merge the pull request as the **bypass actor** (never by weakening the
   rules for everyone):

   ```bash
   GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr merge <n> --repo "$REPO_SLUG" --merge --admin
   ```

   `--admin` is only a client-side flag; the server allows the merge because
   the token belongs to an actor in `main-protection`'s `bypass_actors`
   (`Fiona-hn-mate`, `bypass_mode: pull_request`).

## Who may authorise a bypass, and how it is recorded

- Only the organization owner (or the on-call lead acting for them) may
  authorise a bypass. The authorised bypass is executed through the account in
  `bypass_actors`, never by giving an individual admin rights or disabling a
  ruleset.
- **Every bypass is recorded.** The deployment record, the release/tag and the
  merged pull request remain in the API history. On the Free plan there is no
  bypass-events endpoint, so the audit trail infers it from a merged pull
  request with **no approving review** and from `merged_by`. Lab 12's
  `curriculum/scripts/audit-trail.sh` surfaces it; on GHE it is a first-class
  organization audit-log event.
- Note: ruleset bypass actors do not override **classic branch protection**. If
  the classic protection on `main` also requires reviews (as in this
  repository), the org owner must handle that explicitly — temporarily relax
  that setting for the emergency merge and restore it immediately afterwards,
  recording who did so. Do not leave the protection relaxed.
- Never bypass for convenience; a normal approval is always preferred when a
  reviewer is available.

## Path B — reconcile `main` back into the sprint branch

After Path A, `main` has a fix the sprint branch does not. Do not cherry-pick
the hotfix into an active sprint branch: the copied commit has a new hash, it
conflicts with in-progress work on the same files, and merges back later as a
duplicate change.

1. Let the sprint settle (freeze the branch: stop adding changes and finish
   in-progress work).
2. Open a pull request with `main` as the head and the sprint branch as the
   base:

   ```bash
   gh pr create --repo "$REPO_SLUG" --base feat/<sprint-branch> --head main \
     --title "[Lab NN] Reconcile main into sprint branch"
   ```

   This is a synchronisation, not new work: the head is the default branch, so
   the `branch-name` check is intentionally skipped.

3. Get the normal owner approval, let checks pass, and merge. `main` and the
   sprint branch now share the hotfix commit and a clean history.

## What a merge queue would and would not solve

A merge queue (Team/Enterprise) re-tests each pull request against the current
`main` before merging — it fixes "main moved underneath my pull request". It is
not a hotfix mechanism: it cannot make `main` accept a release when `main` is
unreleasable, and it does not replace an accountable bypass.

<!-- produced-by: Lab 09 — hotfix-path -->
