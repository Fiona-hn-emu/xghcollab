# Lab 07 — Ownership is code

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _`src/domain/` is core money logic. A change there should not merge
without someone from the core team looking at it._

**Estimated time:** 60 minutes
**Prerequisites:** Lab 06

## What you will practise

- **Ownership as a file, not a Slack message.** A path-to-team map that lives in
  git is reviewable, and it is enforced by the platform rather than by
  remembering.
- **How the patterns resolve.** The last matching pattern wins — and you can
  prove it.
- **Building the check the platform cannot express.** The native rule is about
  _paths_; independence of review is a different property, and it needs code.
- **A convention enforced by a job.** Branch names are not a style guide when a
  check reads them.

> **Note.** This lab's verifier reads one file from your **working tree**
> (`docs/runbooks/code-ownership.md`), so run it from the repository root.

## Tasks

### 1. Write `.github/CODEOWNERS`

A team handle must name your organization literally — a file committed to git
cannot read a shell variable — so substitute `{{ORG_LOGIN}}` with your
organization's login (`$ORG_LOGIN` from `curriculum/scripts/env.sh`):

```
# Default owner for everything in this repository.
*                               @{{ORG_LOGIN}}/team-platform

# Core money logic. Last match wins, so this overrides the rule above.
/src/domain/                   @{{ORG_LOGIN}}/team-core

# Operational documentation.
/docs/runbooks/                @{{ORG_LOGIN}}/team-platform

# The training overlay.
/curriculum/                   @{{ORG_LOGIN}}/team-web
```

Note the ordering rule — **the last matching pattern wins**. Deliberately
include a rule that is overridden by a later one, and prove which applies by
opening a pull request that touches both paths and reading who got requested.

### 2. Watch the auto-request happen

Open a pull request touching `src/domain/pricing.ts`. Observe that GitHub
**auto-requests** the team for review.

### 3. Enforce it

Turn on "require review from code owners" for `main`. On a public repository
this is available on the Free plan — **verify it empirically** rather than
assuming. Confirm the merge button stays disabled until a `team-core` member
approves.

### 4. Then build the check the native rule _cannot_ express

Native code-owner review does not stop a team member from approving their own
team's code when they are also the pull request author. Write a
`codeowner-approval` CI job that:

- parses `.github/CODEOWNERS`,
- computes which paths the pull request touched, via the files API:

  ```bash
  gh api repos/$REPO_SLUG/pulls/<n>/files --jq '.[].filename'
  ```

  (`github.event.pull_request.changed_files` is a _count_, not a list.)

- resolves the owning team to the people in it, via the teams API:

  ```bash
  gh api orgs/$ORG_LOGIN/teams/<team>/members --jq '.[].login'
  ```

- fails unless an approving review came from an owner **who is not the pull
  request author**.

This is a real production pattern, not a workaround — teams need it even on
Enterprise, because the platform rule is about _paths_, not about
_independence of review_.

> **The team call needs a credential the job's own token does not have.**
> `GITHUB_TOKEN` is an installation token scoped to a single repository. It
> reads the pull request, the reviews and the changed files without trouble,
> and it answers **404** for the organization — including
> `orgs/<org>/teams/<team>/members`. Team membership is an organization
> question, so the job needs a token with `read:org`, and that token has to
> come from somewhere the workflow can read: a repository secret.
>
> ```bash
> gh auth token | gh secret set ORG_TOKEN
> ```
>
> One command, and the job has it:
>
> ```yaml
> env:
>   GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
>   ORG_TOKEN: ${{ secrets.ORG_TOKEN }}
> ```
>
> Use `GH_TOKEN` for the repository calls and `ORG_TOKEN` for the one team
> call. Set the secret **before** you open the pull request, or the gate runs
> red on a pull request that is actually fine.
>
> > **A missing secret must fail the job loudly.** If the team call's error is
> > swallowed, an empty member list reads as "nobody approved" — a different
> > failure from "this job cannot see the team", and the second one is the
> > one that hides a broken gate. Distinguish them: report the API's error
> > when the call fails, and only report "no approving review came from an
> > owner" when the call succeeded and nobody matched.

> **Check the pull request with the base branch's script, not its own.**
> This is the part that is easy to get wrong, and getting it wrong makes
> the gate worthless. If the job checks out the pull request and then runs
> `curriculum/scripts/check-codeowners.sh` from that checkout, an author
> can edit the script to `exit 0` and wave their own change through — the
> gate would be bypassable by the very pull request it exists to stop.
>
> So the job checks out the base **branch**:
>
> ```yaml
> - uses: actions/checkout@v4
>   with:
>     ref: ${{ github.event.pull_request.base.ref }}
> ```
>
> The script, and the `CODEOWNERS` it reads, come from a commit the pull
> request cannot reach. The pull request's own number and author still come
> from the event payload, so the check is still about _this_ pull request.
>
> **Check out the branch name, not a commit hash.** `base.ref` is a branch
> name, so the checkout resolves it to whatever that branch points at right
> now — always the current gate, never a stale one. `base.sha` looks more
> precise and is not: it is the base commit recorded when the pull request
> was last synchronized, and it does not follow the base branch when the
> base branch moves on its own. Close a pull request and reopen it — the
> ordinary way to re-run a flaky gate — and the `reopened` event still
> carries the old commit, so the job runs a gate that is several commits out
> of date. The rehearsal caught exactly that: a pull request with a correct
> code-owner approval and a red gate, where the gate was running an older
> copy of the check script that had since been fixed.
>
> The same reasoning applies to every gate: a job that runs code from the
> pull request is running the author's code, not the gate. And every job
> should say what it is allowed to do:
>
> ```yaml
> permissions:
>   contents: read
>   pull-requests: read
> ```
>
> **A gate that checks approvals has to run again when the approval
> arrives.** A `pull_request` event fires when the branch is pushed — before
> anybody has reviewed anything. The gate is red then, and it stays red: the
> review lands afterwards and nothing re-runs the job. The pull request sits
> with a failing gate until its author pushes again, which is a strange thing
> to ask of somebody who has already done the review.
>
> So the workflow listens for the review as well:
>
> ```yaml
> on:
>   pull_request:
>   pull_request_review:
>     types: [submitted, dismissed]
> ```
>
> **And the concurrency group has to carry the event name, or the review run
> cancels the pipeline.** The pipeline you built in Lab 06 groups its runs by
> `github.ref` and cancels a superseded one, which is right for two pushes to
> the same branch — they are the same work. A review run is **not** the same
> work: it exists because the approval landed, and the merge gate is waiting
> on the pipeline. With one group, the review run cancels the pipeline run,
> and the ruleset then reads the **cancelled** run for a required context and
> refuses the merge:
>
> ```
> Repository rule violations found
>
> 2 of 3 required status checks are cancelled.
> ```
>
> — even though a later run of the same context passed, and even though the
> pull request is green in the Checks tab. So the group names the event:
>
> ```yaml
> concurrency:
>   group: ci-${{ github.event_name }}-${{ github.ref }}
>   cancel-in-progress: true
> ```
>
> Two pushes are still the same work and still cancel each other: both are
> `pull_request` events, so they share a group.
>
> and the gate job runs on that event too:
>
> ```yaml
> if: github.event_name != 'push'
> ```
>
> One detail follows from it. The job that checks the branch name cannot use
> `github.head_ref` on a `pull_request_review` event — that context is only
> filled for `pull_request` — and it cannot use `GITHUB_HEAD_REF` either,
> because that name belongs to **GitHub**: it is one of GitHub's own
> environment variables, it is empty for a review event, and a step cannot
> replace one of them. So the job passes the branch name under a name of its
> own, and the script reads that:
>
> ```yaml
> env:
>   PR_HEAD_REF: ${{ github.event.pull_request.head.ref }}
> ```
>
> ```bash
> BRANCH="${PR_HEAD_REF:-}"
> ```
>
> A job that read `GITHUB_HEAD_REF` passes on a `pull_request` event, because
> GitHub fills it there — and fails on a `pull_request_review` event, for
> reasons that have nothing to do with the branch name.
>
> The pipeline runs again as well. That is wasteful, and a real project would
> give the gate a workflow of its own so the expensive part is not repeated
> on every review. It is also simple, and it is correct: every check the
> merge gate names is reported again, so none of them is left over from a run
> that happened before the review.

### 5. Also enforce a branch naming convention

With the same technique: a job that checks the head branch name matches

```
^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$|^dependabot/.+
```

The `hotfix` and `lab` prefixes are not optional: Lab 09 creates a `hotfix/…`
branch, and the kit's own branches are `lab/NN-slug`. A regex that rejects them
fails the kit's own pull requests — and if this job is a required status check,
the hotfix pull request cannot merge even with a bypass.

**`dependabot/…` has to be allowed too, and it is a different shape.** A
Dependabot branch is named `dependabot/npm_and_yarn/minimist-1.2.8`: two
segments, an underscore in the first and a dot in the second. A pattern that
covers only your own branches rejects every version-update pull request, and
Lab 11 merges one.

**And the job has to be scoped to the branches the convention is about.** The
convention is about branches that carry **work**. A pull request whose head is
the repository's default branch is not a change: it is a synchronisation, and
Lab 09 opens one to bring a hotfix back into a sprint branch. `main` is not a
name anybody chose for that pull request, so the convention has nothing to say
about it.

So the job does not run on it:

```yaml
if: github.event_name != 'push' && github.event.pull_request.head.ref != github.event.repository.default_branch
```

There is no hole in that. A pull request whose head is the default branch can
only exist if the change is _already on_ the default branch, so there is
nothing in it for the convention to police.

A gate that applies its rule to every pull request rather than to the ones it
is about fails the platform's own legitimate operations — the same defect as a
pattern that rejects `hotfix/…`, and it fails on the lab that comes later.

### 6. Produce the artifact

Write `docs/runbooks/code-ownership.md`: the map, who to ask, how to request an
exception, and why the "not the author" rule exists.

End with:

```
<!-- produced-by: Lab 07 — ownership-codeowners -->
```

## Success criteria

- `.github/CODEOWNERS` exists on `main` and parses.
- A pull request touching `/src/domain/` requested a `team-core` reviewer.
- A `codeowner-approval` job exists in CI and has run.
- `docs/runbooks/code-ownership.md` exists with a correct footer.

## What this solves

_Enforceability + Traceability._ "The core team owns this" becomes an
enforceable rule instead of a Slack message; and every pull request names its
accountable owners.

## Enterprise reality

There are two different things here, and only one of them is paid. The
**branch-protection** sub-setting "Require review from Code Owners" is
available on public repositories on the Free plan — that is what step 3 turns
on. The **ruleset** rule `pull_request.require_code_owner_review` is the paid
variant. On Free and Team, rulesets give you auto-requesting only — which is
exactly why the self-built CI check is worth writing.

## Resume point

The commit you started this lab from:

```
49e8f7f700cff7830b0821b5bb878736818d6736
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
