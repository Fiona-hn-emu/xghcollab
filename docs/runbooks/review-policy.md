# Review policy

Who reviews what, what a request for changes obliges the author to do, and who
may bypass the review gate.

## Who reviews what

- Every pull request needs at least one **approving review from someone other
  than its author**. GitHub refuses an approval from the author with
  `Can not approve your own pull request`.
- The **author** opens the pull request, responds to comments and pushes fixes.
  The **reviewer** reads the diff, leaves inline comments on the lines they
  concern, and submits `APPROVE` or `REQUEST_CHANGES`.
- Ownership follows the teams:

| Path / area     | Owning team     | Why                                           |
| --------------- | --------------- | --------------------------------------------- |
| `src/domain/`   | `team-core`     | core money logic (tax, discount, pricing)     |
| everything else | `team-platform` | application, infrastructure and documentation |
| `web-app`       | `team-web`      | triage only; does not approve changes here    |

- In this single-operator lab environment the reviewer seat is played by the
  teammate account `Fiona-hn-mate`, kept separate from the author `Fiona-hn`
  so the two-actor rule is real.
- Comment on the line, not the person: inline comments attach to code that can
  change; general remarks belong in the review body.

## What "request changes" obliges the author to do

`CHANGES_REQUESTED` is a blocking review state, not a suggestion. While it
stands the pull request is not ready to merge.

For every open request the author must:

1. **Answer it** — push a commit that fixes the problem, or reply in the thread
   explaining why no change is needed.
2. **Re-request review** from the reviewer.

Pushing new commits does not clear `CHANGES_REQUESTED` by itself: the reviewer
has to submit a new review, and their latest state replaces the old one. When
dismiss-stale-reviews is enabled, a fresh push can also dismiss an earlier
approval and send the pull request back to review.

## Merging

A pull request is ready to merge only when all required status checks are
green and the review decision is `APPROVED` (no outstanding changes
requested). Once branch protection or a ruleset requires these, the merge
button and `gh pr merge` enforce them.

## Who may bypass the gate

- **Repository administrators** can bypass classic branch protection with
  `gh pr merge --admin`; the bypass is recorded in the audit trail.
- **Rulesets** apply to administrators too: `--admin` is rejected unless the
  actor is listed in the ruleset's `bypass_actors` (for example a team holding
  the emergency hotfix role). This repository has no protection configured yet;
  Lab 05 adds the rulesets.
- A bypass is for a production emergency (the hotfix path in Lab 09), never for
  convenience, and must be recorded and reviewed afterwards.

<!-- produced-by: Lab 04 — code-review -->
