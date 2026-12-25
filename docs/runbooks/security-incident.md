# Security incident runbook

What to do when a credential leaks — or when a scanner says one might have.
The order matters: **rotate first, then remove**. Assume a secret that reached
a remote, even a private one, has already been harvested.

## Principles

- **Rotate first.** Revoke the leaked credential at the provider and issue a
  replacement before touching the repository. A commit is not the only copy:
  caches, CI logs, forks, clones and automated scanners may already have it.
- **Then remove.** Editing the current commit does not undo the exposure.
  Handle history and copies as well, and make sure the old value is dead.
- **Preserve evidence.** Do not delete the branch, force-push over an incident
  commit, or erase audit logs until the timeline is recorded. A push-protection
  rejection is evidence that the secret never left the machine.
- **Least privilege afterwards.** Replace the credential with a scoped,
  short-lived one; store it in GitHub Secrets or an environment, never in a
  tracked file.

## Detect

- A GitHub **secret scanning alert** or a **push protection** rejection (email,
  Security → Secret scanning, or the `remote: ...` lines on `git push`).
- A gitleaks or Semgrep finding in CI.
- A report from a person, a customer, or a third-party provider.

## Respond

1. **Contain and rotate the credential.** This is step one, not a later
   follow-up. At the provider:
   - revoke the exposed key, token or password immediately;
   - issue a new credential with the smallest scope that works;
   - update GitHub Actions secrets (`gh secret set ... --repo "$REPO_SLUG"`)
     or the environment's secrets, and every other consumer.
     For a GitHub token, revoke it in Settings → Developer settings → Personal
     access tokens. Changing the repository secret alone leaves the old token
     live.

2. **Record the scope of exposure.** Who could read it, and for how long?
   Check provider audit logs for use of the old credential from unexpected IP
   addresses or at unexpected times. If the answer is "maybe", treat it as
   used.

3. **Remove the secret from the repository.**
   - If push protection **rejected** the push, the secret never reached
     GitHub. Replace the literal in the working tree (read it from the
     environment), add a `.env.example` with an empty placeholder, then amend
     the local commit before pushing:

     ```bash
     git add src/infra/config.ts .env.example
     git commit --amend --no-edit
     git push origin <branch>
     ```

     Do **not** use the "unblock secret" URL to allow the push.

   - If the secret was already pushed, remove it in a new commit immediately
     (the old value is already dead because of step 1), then purge it from
     history with `git filter-repo` or BFG. Coordinate any force-push with the
     team; on a protected branch, ask a maintainer to lift the rule briefly
     and restore it afterwards, and record that in the incident.
   - Delete any dangling refs, forks or unneeded branches that contain the
     credential. GitHub caches and pull request refs can keep commits alive.

4. **Close the exposure window and verify.** Confirm the old credential is
   rejected by the provider, the secret-scanning alerts are resolved, and CI
   is green. If the leaked credential was used, follow the provider's incident
   process and your organisation's breach-notification requirements.

5. **Review and prevent.** Ask why the secret reached the commit, add a guard
   (push protection, a gitleaks or Semgrep rule, `.gitignore` entries for
   local env files), and record the timeline and follow-ups in the incident
   notes.

## Quick reference

| Task                      | Command / place                                                                |
| ------------------------- | ------------------------------------------------------------------------------ |
| Check push protection     | `bash curriculum/scripts/check-push-protection.sh "$REPO_SLUG"`                |
| Review secret alerts      | Security → Secret scanning in the repository UI                                |
| Set an Actions secret     | `gh secret set LEGACY_API_KEY --repo "$REPO_SLUG"`                             |
| Amend an unpushed commit  | `git add ... && git commit --amend --no-edit`                                  |
| Purge already-pushed data | `git filter-repo --invert-paths --path <file>`, then coordinate the force-push |

<!-- produced-by: Lab 11 — supply-chain-security -->
