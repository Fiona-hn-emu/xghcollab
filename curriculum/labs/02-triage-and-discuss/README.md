# Lab 02 — Triage and discuss

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _Support escalated five issues overnight. One of them is a design
question nobody has agreed on yet. The PM wants a "what are we doing about X"
thread that is not a task._

**Estimated time:** 60 minutes
**Prerequisites:** Lab 01

## What you will practise

- **Deciding where a question belongs.** A discussion is not a task with a
  title and no owner, and a task is not a place to have an argument.
- **Building a taxonomy you can filter by.** Labels are only useful if the set
  is small, agreed and applied consistently.
- **Closing work without losing it.** A duplicate is a real report; it gets
  closed _and_ pointed at the issue that continues the conversation.
- **Writing a decision down so it outlives the chat window.**

## Step 0 — Seed the support queue

Nothing has filed these five issues yet, so the lab starts by creating them.

First create the labels the taxonomy needs, plus the one extra label that
marks the seeded five. Every `gh` write names its target:

```bash
gh label create "support:" --repo "$REPO_SLUG" \
  --description "Support issues seeded for Lab 02" --color "B60205" 2>/dev/null || true
```

`bug`, `duplicate` and `enhancement` ship by default; `needs-repro`, `P1`,
`P2`, `P3` and `good-first-issue` have to be created with
`gh label create <name> --repo "$REPO_SLUG"`.

Then create the five issues from the bug-report form
(`.github/ISSUE_TEMPLATE/bug_report.yml`), each labelled `support:`, one for
each of these five situations:

| #   | The issue                                                                                      | Its shape                |
| --- | ---------------------------------------------------------------------------------------------- | ------------------------ |
| 1   | Export report returns an empty CSV for orders placed today                                     | the **canonical** report |
| 2   | Export report returns an empty CSV for orders placed today (a second report of the same thing) | a **duplicate** of #1    |
| 3   | The export screen shows a spinner forever, with no log line                                    | needs a **repro**        |
| 4   | Checkout returns HTTP 500 for every customer since 09:00                                       | **P1**                   |
| 5   | The export screen uses a slightly different font from the rest of the app                      | **P3**                   |

```bash
gh issue create --repo "$REPO_SLUG" \
  --title "Export report returns an empty CSV for orders placed today" \
  --body "..." --label "support:"
```

Repeat for the other four. The `support:` label is what the verifier counts —
it tells it which five issues to count, so the count stays meaningful after
the lab adds issues of its own.

## Tasks

### 1. Discussion first

Discussions were already enabled in Lab 00 (`curriculum/setup.md` §5). Confirm
it, and enable it if it is off:

```bash
gh api "repos/$REPO_SLUG" --jq .has_discussions
gh api --method PATCH repos/$REPO_SLUG -F has_discussions=true
```

Create the **RFC** category if the default set does not have one (**Settings →
Discussions → Categories**), then open a Discussion in it: _"Polling vs SSE
for export status?"_. Post a reply.

> **The category is a browser step, and it has to be.** GitHub's GraphQL API
> has no mutation for it — the `Mutation` type offers `createDiscussion`,
> `addDiscussionComment`, `closeDiscussion` and the rest, but nothing that
> creates or renames a category. The REST API has no discussion endpoints at
> all. So a category can only be created where the settings page is.
>
> Once it exists, the discussion itself is scriptable:
>
> ```bash
> cat > /tmp/q-categories.graphql <<'EOF'
> query($owner:String!,$repo:String!){
>   repository(owner:$owner,name:$repo){
>     discussionCategories(first:20){ nodes{ id name } }
>   }
> }
> EOF
> gh api graphql -F query=@/tmp/q-categories.graphql -F owner="$ORG" -F repo="$REPO" \
>   --jq '.data.repository.discussionCategories.nodes[] | select(.name=="RFC") | .id'
> ```

Note what you **cannot** do with a discussion: assign it, give it a due date,
close it. That is not a missing feature — it is the feature. A discussion has
no owner and no deadline because it is not work; it is a question.

### 2. Contrast with an issue

Open a second item as an issue and list the structural differences:

- assignee,
- milestone,
- state reason,
- `Fixes #` linking,
- automatic closure on merge.

### 3. Triage the five support issues

Work through the five you seeded:

```bash
gh issue list --repo "$REPO_SLUG" --label "support:"
```

Apply a taxonomy — `bug`, `P1`/`P2`/`P3`, `needs-repro`, `duplicate`,
`good-first-issue`. Add one with:

```bash
gh issue edit <n> --repo "$REPO_SLUG" --add-label "P1"
```

Note which of these GitHub ships by default and which you had to create — that
list is the first thing to get wrong in a real repository.

Then find the duplicate (issues #1 and #2) and close it by label plus a
comment referencing the canonical issue. Closing a duplicate does not discard
it; it points it somewhere.

### 4. Milestone

Create `v1.4` with a due date and attach the issues that belong to this
release:

```bash
gh api --method POST repos/$REPO_SLUG/milestones \
  -f title=v1.4 -f due_on=2026-12-31T00:00:00Z
```

> `due_on` is a **date-time**, not a date. `-f due_on=2026-12-31` is rejected
> with `422 — 2026-12-31 is not a valid date-time`. GitHub stores the instant
> it is given, and reports it back in the organization's time zone, so the
> date you read afterwards is not always the date you sent.

Read the milestone's closed/total rollup, then note what happens to items past
the due date. Nothing happens. A milestone is a label with a date and a
rollup, not a deadline the platform enforces.

### 5. Produce the artifact

Write `docs/adr/ADR-0001-export-status-transport.md` recording the
Discussion's outcome: context, decision, consequences, alternatives
considered. Follow the template in `docs/adr/README.md`, and add the new ADR
to the index table in that file.

End it with the provenance footer:

```
<!-- produced-by: Lab 02 — triage-and-discuss -->
```

Then commit it and push it to `main` — the verifier reads it from GitHub, not
from your working tree.

## Success criteria

- Discussions enabled.
- An RFC discussion exists with at least one reply.
- The five `support:`-labelled issues carry taxonomy labels.
- Milestone `v1.4` exists with a due date and at least one attached issue.
- The ADR is on `main` with a correct footer and the four sections the
  template asks for.

## What this solves

_Visibility + Traceability._ Open-ended questions do not belong in the task
list, and decisions must outlive the chat window.

## Enterprise reality

GHE adds org-level Discussions — one forum across every repository, which is
the "decision archive" pattern — plus per-repo categories.

## Resume point

The commit you started this lab from:

```
af32a017e3541f9d545caabf660cce89b9241875
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
