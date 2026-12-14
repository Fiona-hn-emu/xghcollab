> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# The GitHub feature glossary

A breadth reference, not a tutorial. One entry per feature: what it is, who uses
it, the question it answers, and which lab exercises it.

Features the curriculum does not exercise are listed anyway, because a
collaboration policy is only as good as your awareness of the features you are
_not_ using. Those entries point at [`enterprise-mapping.md`](enterprise-mapping.md).

## Issues

**What it is** — The unit of work everything else hangs off: a title, a body, a
label set, an assignee, a milestone, and a threaded conversation.

**Who uses it** — Whoever files or picks up work: developers, triagers, product
owners, and the automation that opens an issue when a check fails.

**The question it answers** — "What needs doing, who is on it, and is it stuck?"

**Exercised in** — Lab 01, Lab 02

## Issue types

**What it is** — An organization-level category — bug, feature, task — that you
define once and attach to issues, so triage stops depending on label taste.

**Who uses it** — Triage and engineering managers, who need to count work of
each kind across a whole organization rather than one repository.

**The question it answers** — "How much of our work is fixing things, and how
much is building them?"

**Exercised in** — Lab 02

## Issue dependencies and sub-issues

**What it is** — A parent/child relationship and a blocking relationship between
issues, so a large piece of work can be decomposed without losing the whole.

**Who uses it** — The owner of the epic and the people working its pieces, plus
anyone reading the board looking for what is blocked.

**The question it answers** — "What is this made of, and what is holding it up?"

**Exercised in** — Lab 02

## Labels

**What it is** — A flat, free-form tag you attach to issues, pull requests and
discussions, and one of the few pieces of metadata Projects can group by.

**Who uses it** — Everyone who triages or filters, and the board views that
slice by label.

**The question it answers** — "Which slice of work is this, and which slice is
overdue?"

**Exercised in** — Lab 01, Lab 02

## Milestones

**What it is** — A named target on the issue tracker — `v1.4` — that issues can
be assigned to, so a release has a scope you can point at.

**Who uses it** — Release managers and the people whose work is meant to land
inside it.

**The question it answers** — "What is supposed to be in this release, and how
much of it is still open?"

**Exercised in** — Lab 02

## Discussions

**What it is** — A question-and-answer space attached to a repository or an
organization, where a thread outlives any single pull request.

**Who uses it** — The person with a question too early to file an issue, and the
people who will answer it.

**The question it answers** — "Should we do this, and what did we already
decide?"

**Exercised in** — Lab 02

## Projects v2

**What it is** — A configurable board over issues, pull requests and drafts, with
custom fields, iterations, saved views, a roadmap and formulas.

**Who uses it** — The people running the iteration — a lead, a manager, a
contributor reading the board before they pick something up.

**The question it answers** — "What is in flight this iteration, and what is
about to slip?"

**Exercised in** — Lab 03

## Pull Requests

**What it is** — A proposal to merge one branch into another, carrying the
diff, the conversation, the checks, and the reviews that gate it.

**Who uses it** — The author who proposes the change, and the reviewer who has
to accept it.

**The question it answers** — "What is changing, and has it been agreed?"

**Exercised in** — Lab 01, Lab 04

## PR templates

**What it is** — A skeleton pre-filled into the pull request body, so the
information a reviewer needs is asked for by default rather than remembered.

**Who uses it** — Authors, who are prompted instead of left to guess; and
reviewers, who always get the same four sections.

**The question it answers** — "What changed, and how do I check it?"

**Exercised in** — Lab 01

## Draft PRs

**What it is** — A pull request marked as not ready, which signals intent and
can be reviewed without being merged.

**Who uses it** — Authors who want feedback before the work is finished, and
reviewers who want to see the direction early rather than late.

**The question it answers** — "Is this worth continuing, before it is finished?"

**Exercised in** — Lab 01, Lab 04

## Reviews and review threads

**What it is** — A reviewer's verdict — approve, comment, or request changes —
optionally attached to a specific line of the diff, and replyable to.

**Who uses it** — The reviewer, who is recording a decision rather than having
a conversation; and the author, who can answer a single question instead of
re-reading the whole thread.

**The question it answers** — "Did someone accountable actually agree to this,
and on what grounds?"

**Exercised in** — Lab 04

## CODEOWNERS

**What it is** — A file mapping path patterns to teams or individuals, so the
platform knows who must review a change to a given path.

**Who uses it** — The team that owns a path, and the reviewer who is asked to
sign off on it.

**The question it answers** — "Who is accountable for this file, and what
happens if they are not asked?"

**Exercised in** — Lab 07

## Branch protection

**What it is** — Per-branch settings — required checks, required reviews,
required conversation resolution, push restrictions — that the platform enforces
rather than a person remembering.

**Who uses it** — Repository administrators who set it, and every developer
afterwards, who finds out the rule by hitting it.

**The question it answers** — "What has to be true before anything can land on
`main`?"

**Exercised in** — Lab 05

## Rulesets

**What it is** — The newer, more expressive form of branch protection: multiple
rules, each with its own conditions, targeting branches, tags and releases, and
with bypass lists that say who may override it and why.

**Who uses it** — Platform teams, who need one policy artifact applied across
many repositories rather than the same settings clicked in N places.

**The question it answers** — "What is the rule, what does it apply to, and who
is allowed past it?"

**Exercised in** — Lab 05, Lab 09

## GitHub Actions

**What it is** — The CI/CD platform: workflows committed to the repository that
run on a runner in response to events, with reusable workflows, matrices and
caching.

**Who uses it** — Everyone who waits for the green tick, and the people who
maintain the pipeline that produces it.

**The question it answers** — "Does this change still work, and what is our
repeatable way of finding out?"

**Exercised in** — Lab 06

## Environments and deployment protection rules

**What it is** — A named target for a deployment — `staging`, `production` —
that can require reviewers, wait timers, and branch restrictions before
anything is deployed to it.

**Who uses it** — Release managers, who make the human gate explicit instead of
leaving it to whoever merges.

**The question it answers** — "Who signed off on this going to production?"

**Exercised in** — Lab 08

## Releases

**What it is** — A tagged, described version of the project, with notes, assets
and a binary attached.

**Who uses it** — The person consuming the software, and the release manager
who publishes it.

**The question it answers** — "What shipped, when, and where do I get it?"

**Exercised in** — Lab 08

## Packages

**What it is** — A registry for libraries and container images, so a dependency
is published once and consumed by name and version.

**Who uses it** — The team that owns a shared library and the teams that depend
on it.

**The question it answers** — "Which version of this do we all run, and who
published it?"

**Exercised in** — Lab 08, Lab 10

## Codespaces

**What it is** — A cloud-hosted development environment defined by a
devcontainer file, so every contributor starts from the same image with the
same tools.

**Who uses it** — New joiners and anyone whose local machine does not match the
project's setup.

**The question it answers** — "What does a correctly set-up environment look
like, for someone who has never run this repository before?"

**Exercised in** — Not exercised — see the enterprise mapping. `setup.md` §8
offers it as an optional alternative to the local environment.

## Copilot

**What it is** — An assistant that proposes code in the editor and in pull
request review, from a model trained on public code.

**Who uses it** — Developers, and reviewers who use it to spot problems in a
diff.

**The question it answers** — "What would a plausible implementation of this
look like?"

**Exercised in** — Not exercised — see the enterprise mapping

## GitHub Apps

**What it is** — An installation-scoped identity with its own permissions and
tokens, installed into an organization, replacing the personal token as the
thing automation runs as.

**Who uses it** — Platform teams and anyone writing a bot that needs more than
a script on a laptop.

**The question it answers** — "What identity is this automation acting as, and
what exactly is it allowed to touch?"

**Exercised in** — Not exercised — see the enterprise mapping

## Personal access tokens (classic and fine-grained)

**What it is** — A credential you create for a person or a script to act as you.
The classic token is scoped to a list of repositories; the fine-grained token is
scoped to a list of permissions and an expiry.

**Who uses it** — The person whose automation needs to write to GitHub, and the
administrator who has to revoke it when they leave.

**The question it answers** — "What is this script allowed to do, and for how
long?"

**Exercised in** — Lab 12

## Merge queue

**What it is** — A queue that re-tests each pull request against the current
state of the target branch before merging it, so a pull request cannot be green
when it was opened and red when it lands.

**Who uses it** — Teams on a busy trunk, where the window between "approved" and
"merged" is long enough for `main` to move underneath an approval.

**The question it answers** — "Is this still mergeable, right now, against the
branch it is actually landing in?"

**Exercised in** — Lab 09, as a documented feature rather than an emulated one

## CodeQL

**What it is** — Static analysis that queries the code as a database of
semantic facts, finding injection, path traversal and similar classes of bug
rather than matching patterns.

**Who uses it** — Security engineers and the developers who fix what it finds.

**The question it answers** — "Where does untrusted input reach a dangerous
sink?"

**Exercised in** — Lab 11

## Dependabot

**What it is** — The updater that opens pull requests when a dependency has a
new version or a published advisory, and the alerts feed that tells you which
of your existing dependencies are vulnerable.

**Who uses it** — Developers, who review and merge the bump instead of
discovering the problem in production.

**The question it answers** — "Which of the things we depend on are behind, and
which are known-vulnerable?"

**Exercised in** — Lab 11

## Secret scanning and push protection

**What it is** — A scanner that finds credential-shaped strings in the
repository and its history, plus push protection, which refuses the push that
would introduce one.

**Who uses it** — The developer whose push was blocked, and whoever has to
rotate the credential anyway.

**The question it answers** — "Has a credential been committed, and can we stop
the next one?"

**Exercised in** — Lab 11

## Dependency review

**What it is** — A pull request check that lists what the change adds and
removes from the dependency graph, and can fail it when the addition carries a
known vulnerability.

**Who uses it** — Reviewers of dependency-bumping pull requests, who otherwise
have to trust a bot's judgement.

**The question it answers** — "What does this pull request bring into the
build, and is any of it a bad idea?"

**Exercised in** — Not exercised — see the enterprise mapping

## SBOM and artifact attestations

**What it is** — A machine-readable inventory of what went into a build, and a
signed statement about where that build came from and what it contains.

**Who uses it** — The person answering "were we affected by this CVE?" — which
is a question about your whole estate, not about one repository.

**The question it answers** — "Which of our running services contained the
vulnerable version, and can we prove this artifact is the one we shipped?"

**Exercised in** — Lab 11, for the SBOM itself. Artifact attestations are not
exercised — see the enterprise mapping

## Webhooks

**What it is** — An HTTP callback the platform makes to your service when
something happens in the repository, delivering a payload you act on.

**Who uses it** — Anyone integrating GitHub with a system that was not built for
it — a chat bot, a ticket tracker, a deployment system.

**The question it answers** — "What happens next, automatically, when this
event occurs?"

**Exercised in** — Not exercised — see the enterprise mapping

## REST and GraphQL APIs

**What it is** — The two supported ways to drive the platform programmatically:
REST for stable, resource-shaped calls, and GraphQL for asking a single
precise question across many resources at once.

**Who uses it** — Every piece of automation, including this curriculum — and
anyone building the internal tooling on top of GitHub.

**The question it answers** — "How do I get exactly the answer I need, in one
call, without writing five calls and joining the results myself?"

**Exercised in** — Every lab. The kit's `gh api` calls are REST; `gh project`
is GraphQL.

## Audit log

**What it is** — An Enterprise record of every administrative action taken
across the organization, queryable and streamable to a SIEM.

**Who uses it** — Security and compliance teams, who need to answer "who
changed this, and when?" after the fact rather than reconstructing it.

**The question it answers** — "Who changed what, when, and can we prove it?"

**Exercised in** — Lab 12, emulated by `curriculum/scripts/audit-trail.sh`

## Enterprise Managed Users

**What it is** — A mode where a GitHub account's lifecycle is bound to the
identity provider, so a person who leaves the company loses access because the
directory said so, not because someone remembered.

**Who uses it** — The offboarding team, and security, who wants the deprovision
to be automatic rather than a checklist.

**The question it answers** — "When someone leaves, does their access actually
end?"

**Exercised in** — Lab 12, emulated by running the manual drill for real

## SAML SSO

**What it is** — Single sign-on from an identity provider, so access to
GitHub is granted by the same directory that grants access to everything else.

**Who uses it** — Organizations that have already centralised identity and would
not accept a second, separate copy of the staff list.

**The question it answers** — "Who has access here, and is that list the same
one the rest of the company uses?"

**Exercised in** — Not exercised — see the enterprise mapping

## Insights and repository analytics

**What it is** — The built-in reporting over the repository's own activity —
contributors, pull requests, traffic, and the bus factor hiding in them.

**Who uses it** — Engineering managers, and anyone deciding which path of the
code needs more attention than its line count suggests.

**The question it answers** — "Who actually owns this code, and what does the
workload look like?"

**Exercised in** — Not exercised — see the enterprise mapping

## Security advisories

**What it is** — A private or public advisory describing a vulnerability in a
project, so the people who run it are told before the people who attack it
read the disclosure.

**Who uses it** — Maintainers publishing a fix, and the operators who need to
know whether they are affected.

**The question it answers** — "Is this a version I run, and has the fix
shipped?"

**Exercised in** — Lab 11

## For context only — GitLab, Bitbucket and Azure DevOps

**What it is** — Other platforms that solve the same problems under different
vocabulary: GitLab has merge requests and pipelines, Bitbucket has pull
requests and pipelines, Azure DevOps has pull requests and pipelines plus a
first-class work-item tracker.

**Who uses it** — Anyone whose employer has standardised on one of them, or who
moves between them.

**The question it answers** — "Which of my GitHub habits transfer, and which
ones are GitHub-specific vocabulary I will have to relearn?"

**Exercised in** — Not exercised — see the enterprise mapping. None of them is
exercised by a lab. Knowing the mapping is what makes a collaboration policy
portable: the _rule_ travels, the _mechanism_ is reimplemented.
