# Code ownership

Who owns which paths, who to ask for a review, how to request an exception, and
why an owner who is not the author has to approve.

## The map

`.github/CODEOWNERS` maps paths to teams. **The last matching pattern wins**,
so a later rule overrides an earlier one:

| Pattern           | Owner                         | Covers                                   |
| ----------------- | ----------------------------- | ---------------------------------------- |
| `*`               | `@Fiona-hn-emu/team-platform` | everything not matched by a later rule   |
| `/src/domain/`    | `@Fiona-hn-emu/team-core`     | core money logic: tax, discount, pricing |
| `/docs/runbooks/` | `@Fiona-hn-emu/team-platform` | operational documentation                |
| `/curriculum/`    | `@Fiona-hn-emu/team-web`      | the training overlay                     |

A file under `src/domain/` is owned by `team-core`, not by the default
`team-platform`: both patterns match it, and the later rule wins. GitHub
requests the resolved owning team for review automatically when a pull request
touches its paths.

## Who to ask for a review

- Changes under `src/domain/`: a member of `team-core`.
- Everything else, including `docs/runbooks/`: a member of `team-platform`.
- Changes under `curriculum/`: a member of `team-web`.

The owning team is recorded in the request and in the review, so "who approved
the money code?" has a queryable answer.

## Why "not the author"

Classic branch protection enables **Require review from code owners** on
`main`. That native rule is about paths, not about independence: a member of an
owning team who opens their own pull request continues to satisfy a code-owner
review with their own approval.

The `codeowner-approval` CI job closes that gap. It:

- runs in a checkout of the **base branch**, so the script and CODEOWNERS it
  reads come from a commit the pull request cannot edit;
- resolves the changed files, the owning teams, and their members (using the
  `ORG_TOKEN` repository secret for the organization teams API);
- fails unless there is an approving review from an owner who is **not the
  pull request author**;
- runs again when a review is submitted or dismissed (`pull_request_review`),
  with the event name in the concurrency group so a review run does not cancel
  the pipeline.

A missing or unreadable team call fails loudly; it is never reported as "no
owner approved".

## Branch naming

Branch names for work pull requests must match:

```
^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$|^dependabot/.+
```

The `branch-name` job checks it on pull requests whose head is not the default
branch. `hotfix/...` and `lab/...` are part of the convention, and Dependabot's
two-segment `dependabot/...` names are allowed.

## Requesting an exception

1. The normal path is the only path for routine changes: open the pull request,
   ask the owning team for review, and address every `request changes` thread.
2. For a production emergency, use the documented bypass in the
   `main-protection` ruleset (`bypass_actors`); the bypass is recorded and
   reviewed afterwards (see the hotfix runbook).
3. To change ownership itself, update `.github/CODEOWNERS` through a reviewed
   pull request and get the affected owners to approve the change. Never merge
   an ownership change without the owning team's approval.

<!-- produced-by: Lab 07 — ownership-codeowners -->
