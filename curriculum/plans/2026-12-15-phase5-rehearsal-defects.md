# Phase 5 rehearsal — results and defects

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

The rehearsal ran against `lemonheadhs-rehearsal`, a throwaway organization,
in a separate clone of the kit. Every defect below was found by **running**
the labs, not by reading them. Each one is either **fixed in the kit** (the
teaching was wrong) or **recorded** (the rehearsal could not get past it).

## The labs

| Lab | Verifier | Notes                                        |
| --- | -------- | -------------------------------------------- |
| 00  | 16/16     | setup, least-privilege drill                  |
| 01  | 7/7       | issue → branch → pull request                 |
| 02  | 16/16     | triage and discuss                            |
| 03  | 12/12     | iteration board                               |
| 04  | 4/4       | code review                                   |
| 05  | 12/12     | branch rules                                  |
| 06  | 9/10      | CI as the gate — the Semgrep container fails on the runner |
| 07  | 7/7       | ownership                                     |
| 08  | 8/8       | release environments                          |
| 09  | 6/6       | hotfix path                                   |
| 10  | 5/5       | InnerSource reuse                             |
| 11  | 10/11     | supply chain — the push-protection check reads the wrong field |
| 12  | 11/11     | governance drill                              |

## Defects that made a lab impossible to complete

**1. The ownership gate ran a stale copy of its own script.** The gate
checked out `github.event.pull_request.base.sha`, which is the base commit
recorded when the pull request was last synchronized — it does not follow the
base branch. Reopening a pull request re-ran the gate against a script that
was several commits out of date, and the gate failed a pull request whose
code-owner approval was perfectly good. *Fixed:* the gate checks out
`github.event.pull_request.base.ref`, the branch name, which always resolves
to the current gate.

**2. The ownership gate could not read the organization at all.** `GITHUB_TOKEN`
is an installation token scoped to one repository: it reads the pull request,
the reviews and the changed files, and it answers **404** for
`orgs/<org>/teams/<team>/members`. The team-membership call is an
organization question, and the job's own token cannot answer it. *Fixed:* the
lab teaches a repository secret — `gh auth token | gh secret set ORG_TOKEN` —
and says plainly why.

**3. A swallowed error turned a broken gate into a plausible message.** The
team call's stderr was discarded, so an empty member list read as "nobody
approved" rather than "this job cannot see the team". *Fixed:* the lab says
the failure must be loud, and distinguishes the two.

**4. The gate that checks approvals never re-ran when the approval arrived.**
A `pull_request` event fires when the branch is pushed — before anybody has
reviewed anything. The gate was red then and stayed red. *Fixed:* the
workflow listens for `pull_request_review` as well, and the gate job runs on
it.

**5. The branch name had to travel under a name the job owns.**
`GITHUB_HEAD_REF` is one of **GitHub's own** environment variables: it is
filled for a `pull_request` event, empty for a `pull_request_review` event,
and a step cannot replace one of them. The job now passes the branch name as
`PR_HEAD_REF`.

**6. The `verify` matrix job's checks are reported as `verify (24)` and
`verify (25)`, and a ruleset that requires `verify` matches neither.** The
lab taught that a static job name folds the legs into one check called
`verify`. It does not. *Fixed:* the lab now says the required contexts are
the names GitHub reports — and the rehearsal's ruleset was corrected to match.
Proved with a throwaway branch and a throwaway ruleset: required `verify`,
checks `verify (24)`/`verify (25)`, merge state **blocked**, with every check
green.

**7. The commitlint range reached further back than the pull request.** The
range's base was `github.event.pull_request.base.sha` — the same stale field —
so a pull request was linted over commits nobody touched, and an old commit
with a long header failed the build for a change that did not cause it.
*Fixed:* the range's base is the **merge base** with the base branch.

**8. The cross-repository pull request could not be created.** The lab's
GraphQL mutation names `baseRepositoryId`, which the schema does not accept —
the field is `repositoryId`. And the mutation was not enough: GitHub only
allows a cross-repository pull request when the head repository is a **fork**
of the target. The REST API answers `field head, code invalid` and the
mutation answers *"Something went wrong while executing your query"*, which
says nothing about the missing fork. *Fixed:* `setup.md` §3.1 creates
`platform-api` as a fork of `web-app`, and the lab says so.

**9. A fork starts with its issues switched off,** and Lab 11 proposes the
change in an issue before opening the pull request. *Fixed:* `setup.md` turns
them on.

**10. The release lab asked for a file the kit never shipped.**
`.github/environments/staging.json` was referenced by the command and did not
exist. *Fixed:* the kit ships it.

**11. The two branch-policy booleans cannot hold the same value.** The API
answers 422 — `"custom_branch_policies" and "protected_branches" cannot have
the same value` — and there is no "any branch" setting. *Fixed:* the lab says
so.

**12. A gate that checks approvals cannot see the approval.** Same shape as
defect 4, one step further on: the whole workflow has to re-run, or the check
is left over from a run that happened before the review.

## Defects that made the rehearsal fail for the wrong reason

**13. A dropped connection read as a missing file.** Every verifier's `api()`
helper discarded stderr, so a TLS timeout became "the thing is not there".
*Fixed:* the shared harness now retries a dropped connection and tells a
transport failure apart from an HTTP answer.

**14. The ownership check read a moment that the platform does not keep.**
`requested_reviewers.teams` is empty once a member of the requested team
approves, so the check could never pass on a pull request that had been
approved — which is every pull request. *Fixed:* the verifier accepts either
the outstanding request or the approval from a member of the owning team,
which is the durable trace.

**15. The team that owns most of the code contained only the author.** The
`CODEOWNERS` the lab teaches names `team-platform` as the owner of most
paths, and the topology had one member in it — so every pull request after
Lab 07 sat red. *Fixed:* the teammate is in `team-platform` as well, and the
kit says why.

**16. The branch-name convention rejected Dependabot's branches.** A
Dependabot branch is `dependabot/npm_and_yarn/minimist-1.2.8` — two
segments, an underscore in the first and a dot in the second — and Lab 11
merges one. *Fixed:* the convention allows it.

**17. Dependabot could not re-resolve the lockfile.** pnpm refuses to install
a package published within the last `minimumReleaseAge` minutes, and the
default is large enough that Dependabot's update failed outright: *No
matching version found for prettier@^3.10.3*. The kit never pinned the
setting, so pnpm's moving default decided whether Lab 11's central pull
request existed at all. *Fixed:* the kit pins it, in `.npmrc` where pnpm
reads it.

## Defects in the verifiers

**18. The ownership verifier ran main's code, not the working tree's** — which
is correct for the gate and wrong for a verifier that wants to see the
learner's uncommitted work. Worth knowing before extending one.

**19. The push-protection check reads a field that does not describe a public
repository.** `security_and_and_analysis.secret_scanning_push_protection.status`
answers `disabled` for a public repository whose push protection demonstrably
works: the planted secret in `src/infra/config.ts` was **rejected by the
server**, with the commit and the path named. The check reports the wrong
thing; the policy is on. *Recorded:* Lab 11 is 10/11, and the one failure is
the check, not the control.

**20. The offboarding drill's "prove the access is gone" step proves nothing
on a public repository.** A personal token still reads a public repository
after the person is removed from the organization, because everyone can. The
step works where membership is the access — a private repository — and the
drill does not say so.

## The environment, not the kit

- The network to `api.github.com` drops connections at random. Every script
  that talks to it has to retry, and every verifier has to tell a transport
  failure apart from an answer.
- `gh pr merge` refuses a pull request the API will merge. The CLI checks
  the merge state first and gives up; the API's answer is the server's. When
  the two disagree, the API is the one that counts.
- Deleting a repository needs the `delete_repo` scope, which the token does
  not have. Renaming a repository does not.

## The second review, 2026-12-16

The rehearsal was declared finished with twenty defects and two failing
checks. A review of the finished state found six more — four of them in the
kit, one in the plan, and one in the rehearsal's own environment. They are
listed here because the second review's lesson is the interesting one: **a
rehearsal that ends with a red check has not been reviewed, it has been
stopped.** Two checks were red, and behind them were four more failures
that nothing had looked at.

**21. The plan still taught two verifiers that had already been fixed.** The
kit's `verify-harness.sh` and the Lab 07 verifier were both rewritten by
defect 13 and defect 14, and the plan's copies were never regenerated. So the
plan still taught the verifier with no transport retry, and the Lab 07 check
that reads only `requested_reviewers` — the one that can never pass, because
the request is withdrawn by the very approval the lab is about. *Fixed:* the
plan's copies are re-synced from the files, and the check that does it now
works by position rather than by exact substitution, because exact
substitution can only ever sync forward.

**22. A lab's own pull request failed the lab's own gate.** Lab 09 step 4
teaches opening a pull request `main` → the sprint branch, and the
branch-name job the kit teaches accepts only
`^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$|^dependabot/.+`. `main`
matches neither, so the gate is red on the pull request the lab asks the
learner to open — and the rehearsal's PR sat open for it. *Fixed:* the
convention is about branches that carry **work**, so the job does not run on
a pull request whose head is the default branch. A pull request like that can
only exist if the change is already on the default branch, so there is
nothing in it for the convention to police.

**23. The required checks were red on the last two labs, and a bypass actor
hid it.** The `main` ruleset requires `verify (24)`, `verify (25)` and
`pr-title`, and it has a bypass actor — `team-core`, mode `always`. Lab 11's
and Lab 12's pull requests both merged with `verify (24)` and `verify (25)`
**failing**. The bypass is what let them through, which means the rehearsal
never once exercised the thing the curriculum teaches: a required check that
blocks the merge. A learner without that bypass would have been stuck.

**24. The organization token the ownership gate needed had been revoked.** The
`ORG_TOKEN` secret was populated before the teammate's token was refreshed,
and refreshing a GitHub CLI token issues a new one and revokes the old. The
code-owner job therefore failed every pull request that touched team-owned
paths, with `Not Found (HTTP 404)` and a message about the `admin:org` scope
— a message about the wrong thing, because the token was fine and the copy
of it in the secret was not. *Fixed:* the secret is set from the current
token, and the gate is green again.

**25. The Semgrep container never started.** `semgrep/semgrep` ships with **no
`ENTRYPOINT`** and a `CMD` of `["semgrep", "--help"]`. GitHub's `docker://`
action passes `args` as the container's *command*, so `args: scan --config
.semgrep` replaces that command with a bare `scan`, and the container dies
before semgrep starts:

```
OCI runtime create failed: runc create failed: unable to start container
process: error during container init: exec: "scan": executable file not
found in $PATH
```

The kit never said how to invoke it, so the learner had to invent one, and
the obvious one fails. *Fixed:* the lab states the invocation —
`entrypoint: semgrep`, named and not a path, because the binary is on `$PATH`
under that name — and says how to recognise an image without one.

**26. The push-protection check read a field that describes a toggle.**
`.security_and_analysis.secret_scanning_push_protection.status` answers
`disabled` for a **public** repository whose push protection is
demonstrably on: the field describes a setting that only exists for a private
repository with GitHub Advanced Security. A public repository is protected on
every push and has no toggle to report. No other read-only endpoint
describes it either — the organization audit log is not available on a free
plan, and the secret-scanning alerts endpoint answers 404 with "Secret
scanning is disabled on this repository" while push protection is still
blocking the push. *Fixed:* the check measures the control instead of
reading about it. It offers the server a fabricated credential as a **blob**
— the blob endpoint is where the server decides, so a rejected blob leaves
nothing behind — and asserts the rejection. The same correction applies to
the capability probe's row, and to the hint that pointed the learner at the
misleading field.

**27. The capability probe's CodeQL row read a field that is absent.**
`.security_and_analysis.code_scanning.status` is not reported at all for a
public repository, even though the platform runs CodeQL on it. The row read
it anyway, and would have reported code scanning as unavailable on every
public repository in the curriculum. *Fixed:* the row asks the code-scanning
alerts endpoint, which answers.

**28. The learner's own regression test did not typecheck.** The repository's
`tsconfig.json` sets `noUncheckedIndexedAccess`, so the natural way to read
the second line of a CSV export — `csv.split('\n')[1]` — is `string |
undefined` and does not compile. The lab asks for a test and the pipeline the
learner built in Lab 06 runs `tsc --noEmit`, so the test the lab asks for
fails the gate the lab itself installed. *Fixed:* the lab says so, and shows
how to say what you mean instead of asserting it away.

**29. The review run cancelled the pipeline, and the merge gate read the
cancellation.** The workflow listens for `pull_request` and for
`pull_request_review` — the second so the approval gate runs again when the
approval lands. The concurrency block grouped its runs by `github.ref` alone,
with `cancel-in-progress: true`. Both events produce the same `github.ref`,
so the review run **cancelled** the pipeline run, and the ruleset then read
the cancelled run for a required context and refused the merge:

```
Repository rule violations found

2 of 3 required status checks are cancelled.
```

— while a later run of the same context had passed, and the pull request
was green in the Checks tab. *Fixed:* the group carries the event name,
`ci-${{ github.event_name }}-${{ github.ref }}`. Two pushes to the same
branch are still the same work and still cancel each other; a review is not
the same work, and it must not cancel the pipeline the merge gate is waiting
on.

### The lesson the second review adds

Defect 25 was a red step at the top of the pipeline. Because it was red,
every step below it — `format:check`, `typecheck`, `pnpm test` — never ran.
Two of them had their own failures, waiting behind it.

**A rehearsal that stops at the first red check has not finished.** The
thirteenth lab is not the last word on the eleventh, and a green pipeline is
not a pipeline whose later steps have ever run. The end state of a rehearsal
has to be a pipeline that is green **all the way down**, with every step
having reported.

## What the rehearsal proved

The kit's own gates were broken in three ways that no reading of the kit
would have found: a gate that ran a stale script, a gate that could not see
the organization, and a gate that never re-ran when the approval arrived.
And the lab that teaches the gate was the one that found all three.

The second round added three more of the same shape. A gate that applied its
rule to the wrong population (the branch-name job, and Lab 09's own pull
request). A gate whose credential had been revoked underneath it. A gate that
ran a command the image could not start. Every one of them was found by
running the thing, and none of them was visible by reading it.
