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

## What the rehearsal proved

The kit's own gates were broken in three ways that no reading of the kit
would have found: a gate that ran a stale script, a gate that could not see
the organization, and a gate that never re-ran when the approval arrived.
And the lab that teaches the gate was the one that found all three.
