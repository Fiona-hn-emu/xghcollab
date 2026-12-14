# Lab 00 — Provision the environment

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _You joined Northwind Trading this morning. IT gave you a GitHub
account. The platform team handed you a repository and a wiki page nobody has
updated since 2024. Get access to exactly the right things — no more, no less._

**Estimated time:** 45 minutes
**Prerequisites:** none

## What you will practise

- Naming an environment **from your own identity** instead of hard-coding one,
  so the kit works on any account.
- Granting access **per team** rather than per person, so it is auditable and
  so it can be revoked in one place.
- Proving a permission boundary by **attempting the thing that should fail**,
  not by reading a table of what the roles say.
- Writing an onboarding guide that a human can actually follow.

## Tasks

### 1. Follow the runbook

`curriculum/setup.md` is the runbook for this lab, sections 0 through 9. It
covers, in order: claiming your names, fixing the git transport, checking the
toolchain, granting `gh` the scopes it needs, creating the teammate account,
creating the organization and its three teams, creating the sibling
repositories, moving this repository into the organization, granting the teams
access, enabling the repository features, personalising the issue template, and
probing what your plan actually supports.

This lab is the checkpoint at the end of it. Work through the runbook, then
come back here.

### 2. Least-privilege drill

`curriculum/setup.md` §4.1 _is_ the drill. It grants the teammate `Triage` on
`web-app` — they inherit `push` on the lab repository from `team-core` — and
then has you attempt four actions **as the teammate**:

| #   | Attempt                             | Command                                                                                |
| --- | ----------------------------------- | -------------------------------------------------------------------------------------- |
| a   | push a branch to the lab repository | `git push origin lab/00-drill`                                                         |
| b   | merge a pull request                | `gh pr merge <n> --repo "$REPO_SLUG" --admin`                                          |
| c   | change repository settings          | `gh api --method PATCH "repos/${REPO_SLUG}" -F has_issues=false`                       |
| d   | create a branch in `web-app`        | `gh api --method POST "repos/${REPO_WEB_APP}/git/refs" -f ref=refs/heads/lab/00-drill` |

Run them without switching accounts, by passing the teammate's token:

```bash
export GH_TOKEN="$(gh auth token --user "$TEACHME")"
```

**Some of these will succeed and some will not. Which one is the lesson.**
Write down what each permission level could and could not do, and what
surprised you — the next task is where that goes.

### 3. Write the onboarding guide

Write `docs/onboarding/01-first-week.md`: the guide you would hand the next
joiner. It must cover:

- how to get access,
- what a team is,
- which repositories exist and who owns each,
- how to get a change reviewed.

End it with the provenance footer:

```
<!-- produced-by: Lab 00 — setup -->
```

Then commit it and push it to `main`. The verifier reads it **through the
contents API**, not from your working tree, so a local file that was never
pushed does not count:

```bash
git add docs/onboarding/01-first-week.md
git commit -m "docs: add the first-week onboarding guide"
git push origin main
```

## Success criteria

- `gh api "orgs/$ORG_LOGIN"` succeeds; three teams exist; the teammate is an
  org member and in `team-core`; the three sibling repos exist; the lab repo
  is owned by the org; `gh auth status` lists two accounts.
- `.github/ISSUE_TEMPLATE/config.yml` names your organization and contains no
  `{{ORG_LOGIN}}` placeholder.
- `docs/onboarding/01-first-week.md` is on `main` (the verifier reads it
  through the contents API), ends with the correct footer, and contains the
  word "team" at least three times.

## What this solves

_Visibility_ and _Enforceability_ begin with permission boundaries. Access is
granted deliberately, per team, and is auditable — not scattered across twelve
direct invitations.

## Enterprise reality

On GitHub Enterprise with Enterprise Managed Users this whole step is
IdP-driven. Provisioning, group mapping and deprovisioning happen through your
identity provider, and nobody has to remember to remove anyone.

## Resume point

The commit you started this lab from:

```
d24345fb8c83a1d4bcc8060bc57cf33e06eb4991
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branch — and write it here. It is how you come back if you get
lost.
