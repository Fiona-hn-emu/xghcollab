# Your first week

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

This is the guide you would hand to the next engineer to join this
organization. It is short on purpose: by the end of it you should be able to
get access, make a change, and get it reviewed without asking anyone.

## How to get access

Access to this organization is granted **per team**, never per person. There
is no list of people who have been given a role on a repository; there are
three teams, each with a permission level on the repositories it owns.

So getting access is a two-step conversation:

1. Ask the organization owner which team you belong to. `team-core` owns the
   money logic, `team-platform` owns the APIs and the pipelines, `team-web`
   owns the web clients. Most engineers are on exactly one of them.
2. Ask an owner to add you to that team. The owner runs one command, and the
   grant is visible in the team's repository list afterwards.

There is deliberately no "everyone" team. If you need access to a repository
whose team you are not on, you either join that team or ask for a one-off
grant that an owner records — a request that gets a 403 is a clearer signal
than a permission you were quietly handed.

## What a team is

A team is a named group with a permission level on a set of repositories.
That is the whole idea: one place to grant access, one place to revoke it,
and a history that says who could do what and when.

The three teams in this organization are deliberately **asymmetric**:

| Team            | Members              | Holds                        |
| --------------- | -------------------- | ---------------------------- |
| `team-core`     | you and the teammate | `push` on the lab repository |
| `team-platform` | you                  | `push` on the lab repository |
| `team-web`      | the teammate         | `triage` on `web-app`        |

The asymmetry is the point. `team-web` holds `triage` and **not** `push`, so
the teammate can read `web-app`, triage its issues and comment on pull
requests, but cannot write a branch to it. And `team-platform` holds `push`
without `team-web` being able to touch the same repository, so the boundary
between "can review" and "can change" is a fact about a team rather than a
promise from a person.

## Which repositories exist, and who owns each

| Repository     | Owner             | What it is                                               |
| -------------- | ----------------- | -------------------------------------------------------- |
| `xghcollab`    | this organization | the lab repository — the product code and the curriculum |
| `platform-api` | this organization | the HTTP APIs the web client calls                       |
| `shared-lib`   | this organization | code shared between the two                              |
| `web-app`      | this organization | the web client                                           |

Every repository is owned by the **organization**, not by a person. That is
what makes the grants above revocable: offboarding removes a person from
their team, and the access goes with them, without anybody touching the
repositories.

## How to get a change reviewed

1. **Branch.** `feat/…`, `fix/…`, `docs/…`, `chore/…` or `hotfix/…` — the
   branch name is not decoration; CI checks it.
2. **Push and open a pull request** against `main`. The PR title carries the
   convention `[Lab NN] …`, and the `pr-title` check will say so if it does
   not.
3. **CODEOWNERS routes the review.** The file names the _teams_ that must
   review a path — `team-core` for the domain layer, `team-platform` for the
   application layer. GitHub asks those teams, not a person, so the request
   survives someone being on holiday.
4. **A teammate with `push` approves.** `team-core` holds `push` on the lab
   repository, so the teammate inherits it and can approve. Approval is not
   administration: approving is a write, administering the repository is not.

## What surprised me

Running the least-privilege drill from `curriculum/setup.md` §4.1 as the
teammate, rather than reading the table of what the roles say, is what
settled this page. Pushing a branch to the lab repository **succeeded**,
because `team-core` holds `push` there and team membership is inherited, so
the teammate's access is a property of the team rather than of an
invitation. Merging a pull request **also succeeded**, for the same reason —
and that surprised me more than anything else on this page: I had expected
merging to be the privileged action and pushing to be the ordinary one, and
it is the other way round. `--admin` did not change that; it bypasses branch
protection, not repository administration.

Changing repository settings was **refused**, and creating a branch in
`web-app` was **refused** too — the first because administration belongs to
the owner, the second because `team-web` holds `triage`, and `triage` lets
you manage issues and reviews but not write code. The interesting part is
that the second refusal is a _team_ fact: give the teammate `push` on
`web-app` and the same command would succeed without anyone touching a
person's permissions at all.

<!-- produced-by: Lab 00 — setup -->
