# Code ownership

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

Who reviews which path, how the platform enforces it, and what it cannot
enforce on its own.

## The file

`.github/CODEOWNERS` names, for each path, the **team** that owns it:

```
*                               @ORG/team-platform
/src/domain/                   @ORG/team-core
/docs/runbooks/                @ORG/team-platform
/curriculum/                   @ORG/team-web
```

Two things about it are worth stating outright.

**It names teams, not people.** A team is a group with a permission level; a
person is a member of one. Naming the team means the request survives
someone being on holiday, and it means revoking access is one operation on
one team rather than a hunt through a list of collaborators.

**The last matching pattern wins.** For a file under `src/domain/`, two
patterns match — `*` and `/src/domain/` — and the later one applies. This is
not a detail: it is what lets a broad default rule coexist with narrow
exceptions. A pattern with a leading `/` is anchored to the repository root;
without one, it matches at any level.

## What the platform does with it

When a pull request touches a path, GitHub **auto-requests** the owning team
for review. Nobody has to remember to ask — the request is a consequence of
the file.

The ruleset's `pull_request` rule carries `require_code_owner_review: true`,
so a pull request that touches owned code cannot merge until the owning team
approves. On a public repository this is available on the Free plan — worth
verifying empirically on your own repository rather than assuming, because
the availability has moved between plans before.

## What the platform cannot do

The native rule is about **paths**. It says nothing about **independence of
review**.

Concretely: if you are a member of `team-core`, and you open a pull request
that touches `src/domain/`, GitHub requests `team-core` for review — and
when you approve your own pull request, the platform is satisfied. The rule
has been met. Two people are not involved.

That is why the `codeowner-approval` job exists in CI. It reads
`.github/CODEOWNERS`, works out which paths the pull request touched (through
the files API — `github.event.pull_request.changed_files` is a _count_, not a
list), works out who owns them, and then checks the thing the platform does
not: that an approving review came from an owner **who is not the author**.

This is not a workaround. Teams need it on Enterprise too, because the
platform rule was never about independence — it was about paths, and paths
are the only thing it has an opinion about.

## The branch-name convention

The same job family enforces the branch naming convention:

```
^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$
```

`hotfix` and `lab` are not decoration. The hotfix lab creates a `hotfix/…`
branch, and the kit's own branches are `lab/NN-slug`; a pattern that rejects
them rejects the curriculum's own branches. The convention exists so that a
branch name says what kind of change it is before anyone opens it — and so
that a script can tell a feature branch from a hotfix branch without
reading the commits.

## How to change an ownership rule

1. Change `.github/CODEOWNERS` in a pull request, like any other file. It
   is reviewable in a diff, which is the point of having it in the
   repository rather than in the settings.
2. Make sure the change does not leave a path unowned. A path no pattern
   matches falls back to the last `*` rule — if there is no `*` rule, it has
   no owner, and nothing will be requested for it.
3. A change to ownership is a change to who reviews your work. Get it
   reviewed by the team losing the ownership as well as the team gaining
   it.

<!-- produced-by: Lab 07 — ownership-codeowners -->
