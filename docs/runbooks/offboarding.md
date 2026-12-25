# Offboarding runbook

What to do when someone leaves the organization. The goal is to remove access in
an order that is provable and leaves no dangling memberships or credentials.

## Order of operations

**Teams first, then organization, then prove, then revoke.**

Removing the organization membership first leaves team memberships dangling and
the next team DELETE answers `404`. Removing access while the token is still
valid lets you prove the removal worked; revoking the credential first would
leave you unable to test.

### 1. Capture a token before removing anything

```bash
TEACH_TOKEN="$(gh auth token --user "$TEACHME")"
```

Keep the token out of shell history and logs. The token is used in step 4 only
to prove the access is gone; it is revoked in step 5.

### 2. Remove the person from every team

List the teams the person belongs to and remove each membership, for example:

```bash
gh api --method DELETE "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"
gh api --method DELETE "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"
```

If the organization has more teams, repeat for every team they belong to
(`GET /orgs/$ORG/teams` and check each membership). Team membership should be
removed while the organization membership still exists, so each DELETE
succeeds and is auditable.

### 3. Remove the organization membership

```bash
gh api --method DELETE "orgs/$ORG/memberships/$TEACHME"
```

### 4. Prove the access is gone, using the captured token

```bash
GH_TOKEN="$TEACH_TOKEN" gh api "repos/$REPO_SLUG" --jq .full_name 2>&1 | head -2
```

The request must fail (for example `404 Not Found`) or return no repository
access. Record the response as evidence. Only after this check should the
credential be revoked — once the token is gone you cannot "try an action as
them" again.

### 5. Revoke the credential

- For a GitHub CLI login: `gh auth logout --user "$TEACHME"`.
- For a personal access token: revoke it in the user's GitHub settings
  (Settings → Developer settings → Personal access tokens).
- Also remove SSH/GPG keys, GitHub App authorisations, deploy keys, repository
  collaborators, package registries and any cloud/IdP sessions in the same
  change window.

### 6. Re-invite for the drill (training repository only)

The labs need the teammate account for a re-run. The organization membership
alone is not enough — the teammate must be back in the teams too, or the
review, the bypass and the code-owner approval all fail on the next run.

```bash
gh api --method PUT "orgs/$ORG/memberships/$TEACHME" --jq .state
gh api --method PUT "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"
gh api --method PUT "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"
```

A re-invited member may remain `pending` until the invitation is accepted;
check the membership state with
`gh api "orgs/$ORG/memberships/$TEACHME" --jq .state`.

## Enterprise checklist

- **Inventory first:** organization role, every team, repository collaborators
  and outside collaborators, GitHub Apps, personal access tokens, OAuth
  applications, SSH and GPG keys, deploy keys, secrets they could read, and
  package/registry access.
- **Ownership:** reassign CODEOWNERS-owned areas, issues, milestones, projects,
  pending reviews and release/approval duties before removing access.
- **Evidence:** keep the API responses for each removal (team DELETE, org
  DELETE, failed access check after removal) and the credential revocation time;
  the audit trail should show who removed access and when.
- **Secrets:** rotate any shared secret the leaver could read (deploy keys,
  environment secrets, service tokens); removing access does not invalidate a
  secret they already copied.

## EMU and the enterprise difference

On GitHub Enterprise with Enterprise Managed Users (EMU), identity is owned by
the company's IdP: deprovisioning the user in the IdP automatically removes the
managed account and its access, and the account cannot be re-added outside the
IdP flow. Without EMU, offboarding is a manual checklist like this one — and
"they still had access to three repositories" is a real and common incident
when one of the steps above is skipped.

<!-- produced-by: Lab 12 — governance-drill -->
