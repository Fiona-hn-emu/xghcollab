# First week

The guide you would hand the next joiner of `lemonheadhs-emu/xghcollab`,
written by someone who had just been through it.

## How to get access

You do not ask a person for access to this repository. You ask for a **team**.

Access in this organization is granted to a team, and a team is granted access
to a repository. Nobody is invited to the repository directly, and nobody is
given a personal exception. The three teams are:

| Team            | Who is in it         | What it may do                           |
| --------------- | -------------------- | ---------------------------------------- |
| `team-core`     | you and the teammate | `push` on the lab repository `xghcollab` |
| `team-platform` | you                  | `push` on the lab repository `xghcollab` |
| `team-web`      | the teammate         | `triage` on `web-app`, and nothing else  |

To be added to a team, ask the organization's owner. The answer is a team
membership, and it is recorded — `gh api "orgs/lemonheadhs-emu/teams/team-core/memberships/<you>"`
answers with the state, so "did that land?" is a question with an answer
rather than a question for a person.

## What a team is

A team is a group of people with a name, inside the organization, that access
is attached to. Two things follow from that, and both of them are the point.

**A team is the unit of permission.** Not a person. If the teammate leaves
tomorrow, `team-core` keeps its `push` on the lab repository and the next
person joins it — no repository is touched, no invitation is revoked, and no
`git` history is rewritten. Permissions outlive the people who hold them.

**A team is auditable.** `gh api "orgs/lemonheadhs-emu/teams/team-core/repos"`
lists every repository the team can touch and exactly what it may do with
each one. That is the whole access review, in one command.

The teams are deliberately **asymmetric**. `team-core` and `team-platform` can
push to the lab repository; `team-web` can only _triage_ `web-app`. That
asymmetry is not decoration — Lab 10's cross-repository pull request needs a
second actor who can read `web-app` and open a pull request against it but
cannot push to it, and that is `team-web`.

## Which repositories exist, and who owns each

All four are public, and all four belong to the organization `lemonheadhs-emu`.

| Repository                     | What it is                                                   | Who owns it                  |
| ------------------------------ | ------------------------------------------------------------ | ---------------------------- |
| `lemonheadhs-emu/xghcollab`    | The lab repository. This one. Everything below happens here. | `team-core`, `team-platform` |
| `lemonheadhs-emu/web-app`      | A client repository. Empty on purpose.                       | `team-web` (triage)          |
| `lemonheadhs-emu/platform-api` | A **fork** of `web-app`. Empty on purpose.                   | —                            |
| `lemonheadhs-emu/shared-lib`   | A shared library. Empty on purpose.                          | —                            |

`platform-api` is a fork rather than a fresh repository, and it has to be: a
pull request whose head lives in another repository is only possible when that
repository is a fork of the repository the pull request targets. Lab 10 opens
one across that boundary, and GitHub rejects every other shape of it.

The three siblings start empty on purpose. You will build them.

## What the permissions actually let you do

This is the least-privilege drill, run against this organization as
`lemonheadhs-mate` — the teammate account — with its own token and without
switching accounts. Two of the four attempts were allowed and two were not.

| #   | Attempt                             | Result                                                                |
| --- | ----------------------------------- | --------------------------------------------------------------------- |
| a   | push a branch to the lab repository | **Allowed.** `team-core` holds `push`, so the teammate inherits it.   |
| b   | merge a pull request                | **Allowed** — and this is the surprise. See below.                    |
| c   | change repository settings          | **Denied** (HTTP 404). Administration belongs to the owner.           |
| d   | create a branch in `web-app`        | **Denied** (HTTP 404). `team-web` holds `triage`, which cannot write. |

**What surprised me** was attempt (b). `push` sounds like "can push commits",
and it turns out to also mean "can merge any pull request into `main`" —
because this repository has no ruleset and no branch protection yet, nothing
stops it. The teammate merged a pull request it had not even authored.

That is the thing to remember before Lab 05. **On an unprotected repository,
`push` is a bigger permission than it looks like.** Lab 05 adds a ruleset that
requires an approving review, and Lab 07 adds code-owner review on top; from
then on, having `push` is not enough to merge. The drill was run before those
labs on purpose: it records the starting point, so the change is visible
later.

The other surprise was smaller but just as easy to get wrong: **the refusals
came back as HTTP 404, not HTTP 403.** The API does not tell you "you are not
allowed" for these writes; it tells you "not found". A denial that looks like
a missing resource is easy to misread as "I typed the path wrong", and the
time goes into debugging the path instead of the permission.

## How to get a change reviewed

1. **Open an issue first** if the change is anything larger than a fix. The
   issue is where the discussion happens, and it is what the pull request
   links back to. Lab 01 is the first one.
2. **Work on a branch named for its kind** — `feat/…`, `fix/…`, `docs/…`,
   `chore/…`, `hotfix/…` — and never on `main`. The name is not a style
   guide: a CI job reads it and fails the build if it does not match, and
   Lab 07 writes that job.
3. **Open a pull request** against `main`, with a title that starts
   `[Lab NN]`. Another CI job reads that too.
4. **Ask the owning team for review.** `CODEOWNERS` maps paths to teams, and
   GitHub asks the owning team automatically when you open the pull request.
   `src/domain/` belongs to `team-core`.
5. **Wait for the checks.** The `verify` job runs the test suite on every
   Node version the project supports, and the merge gate names it explicitly.
   A pull request with a red required check does not merge — that is the whole
   point of the gate.
6. **Merge only when the gate says so.** If you need to merge anyway — a
   production emergency — that is what the **bypass list** is for, it is
   recorded, and Lab 09 and Lab 12 show you both how to use it and where the
   record of it lives. Use it deliberately, and never for convenience.

<!-- produced-by: Lab 00 — setup -->
