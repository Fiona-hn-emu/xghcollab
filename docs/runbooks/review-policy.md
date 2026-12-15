# Review policy

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

Who reviews what, what "request changes" obliges the author to do, and who may
bypass the gate. This is the policy the repository's own review history is
held to.

## Who reviews what

| Change                            | Reviewer                               | How the reviewer is chosen                                                   |
| --------------------------------- | -------------------------------------- | ---------------------------------------------------------------------------- |
| Anything under `src/domain/`      | `team-core`                            | `CODEOWNERS` names the team, not a person, so the request survives a holiday |
| Anything under `src/application/` | `team-platform`                        | as above                                                                     |
| Everything else                   | one approving reviewer, not the author | the branch's protection rule                                                 |

**The author never reviews their own pull request.** GitHub refuses it:
`Review Can not approve your own pull request`. This is not a policy we
invented — the platform enforces it, because a self-approval carries no
information. If you are the only person on a team, the honest consequence is
that the change waits for a second person, or for an explicitly recorded
exception under "Who may bypass the gate" below.

A **request changes** is not a veto and not a comment. It is a statement that
the change is not ready, and it blocks the merge until the author either
pushes a fix or a reviewer withdraws it.

## What "request changes" obliges the author to do

1. **Reply in the thread**, on the line the comment is attached to, before
   changing anything. The reply says what you concluded — not that you agree.
2. **Push a fix.** A request for changes is not satisfied by a commit
   message.
3. **Add a test that fails without the fix.** This is the part that is easy
   to skip and the part that matters: a fix with no test can be undone by
   the next person who does not know why the line looks like that, and the
   regression comes back silently.
4. **Ask for the review again.** The reviewer withdraws the request for
   changes by approving; until then the change stays blocked.

The point of the exercise is the round trip: an author, a reviewer, and two
states on the same pull request — `CHANGES_REQUESTED` and then `APPROVED`.
Both are on the record, and both are visible to whoever reads the history
later.

## Who may bypass the gate

Nobody, silently. A bypass is allowed only in these two forms:

- **The repository's branch protection** lists the roles that may push or
  merge without the usual checks — and the bypass is **recorded in the audit
  log**, so it can be found afterwards.
- **An organisation ruleset** replaces classic protection. A ruleset applies
  to administrators too, and the only exemptions are the actors listed in
  its `bypass_actors`. This is the important difference: with classic
  protection an administrator can merge anyway; with a ruleset, an
  administrator is subject to the rule like everyone else, unless the rule
  says otherwise.

So the honest answer to "can I just merge this?" is: you can, but you will
leave a record, and on a ruleset-governed repository you cannot unless you
are on the bypass list.

<!-- produced-by: Lab 04 — code-review -->
