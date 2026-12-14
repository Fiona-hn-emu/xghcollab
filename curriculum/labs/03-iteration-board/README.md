# Lab 03 — The iteration board

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _Sprint planning. The lead wants one board spanning the team's
work, visible without asking anyone._

**Estimated time:** 60 minutes
**Prerequisites:** Lab 02

## What you will practise

- **Deriving the board instead of maintaining it.** A board whose cards are
  the same objects as the issues and pull requests cannot drift out of sync the
  way a spreadsheet does.
- **Configuring the vocabulary.** Fields and their options are how the team
  says things; a board with someone else's vocabulary is a board nobody uses.
- **Letting the platform do the bookkeeping.** A status transition that a human
  performs is a status transition that eventually gets forgotten.
- **Reading the same thing the tooling reads.** The board is addressed by
  URL and number, and the distinction trips everyone once.

## Tasks

### 1. Refresh the token scope

```bash
gh auth refresh -s project
```

Then `gh project list --owner "$ORG"` must work. Without the scope it fails
with `missing required scopes [read:project]`.

### 2. Create the board under the organization

```bash
gh project create --owner "$ORG" --title "Northwind — Sprint 1"
```

An org-owned board is the org-level-Projects story this lab tells — and it is
the one `reset.sh` can delete.

### 3. Add the Lab 01 and Lab 02 issues and pull requests

First by hand in the web UI, then via the CLI. The item is identified by its
**URL**; the positional argument is the _project_ number:

```bash
gh project item-add <project-number> --owner "$ORG" \
  --url "https://github.com/${REPO_SLUG}/issues/<n>"
```

### 4. Add the fields

- **`Status`** — single select: `Todo`, `In Progress`, `In Review`, `Done`.
  Projects v2 already has a built-in **Status** field, so do not create a
  second one — either **edit the built-in field in the web UI** and add the
  `In Review` option, or create a distinctly-named field instead:

  ```bash
  gh project field-create <project-number> --owner "$ORG" --name Stage \
    --data-type SINGLE_SELECT --single-select-options "Todo,In Progress,In Review,Done"
  ```

- **`Iteration`** — an iteration field with dates for two sprints. **The CLI
  cannot create this field**: `field-create --data-type` accepts only `TEXT`,
  `SINGLE_SELECT`, `DATE` and `NUMBER`. Add it from the project's **Add field**
  menu in the web UI.

- **`Estimate`** — a number field:

  ```bash
  gh project field-create <project-number> --owner "$ORG" --name Estimate --data-type NUMBER
  ```

### 5. Move items between iterations

Set the second iteration's dates to a sprint and move cards into it.

### 6. Build a view

A view filtered to `Iteration = Sprint 1 AND Status ≠ Done`, sorted by
`Estimate`. Note that views are configured in the web UI, not the CLI.

### 7. Automate the status transition

A board you update by hand is a spreadsheet with extra steps. Open the
project's **Workflows** menu (⋯ → **Workflows**). GitHub switched two workflows
on when the board was created, and they are already running:

| Workflow                | Trigger                                           | What it does            |
| ----------------------- | ------------------------------------------------- | ----------------------- |
| **Item closed**         | an issue or pull request in the project is closed | sets `Status` to `Done` |
| **Pull request merged** | a pull request in the project is merged           | sets `Status` to `Done` |

The workflows move the **built-in `Status` field**. If you took the `Stage`
route in task 4, the built-in `Status` is still on the card — watch that one
move.

**Make one fire.** Open a throwaway issue — _"Automation demo"_ — add it to
the board, and then close it. Do **not** drag the card: watch `Status` change
to `Done` by itself. That is the automation doing your job, and it is the
thing a board is for.

**Then look at where a team would change it.** Open **Workflows → Item closed →
Edit** and see what the workflow lets you configure — the `Status` value it
sets. If it offers a different option, point it at `In Review` and save it;
the next item you close lands in `In Review` instead of `Done`. That single
setting is where a team encodes what "finished" means to them.

The merge-triggered workflow behaves the same way: put a pull request on the
board _before_ you merge it, and the card moves on the merge. The third route
— a workflow you write that calls the Projects GraphQL API — is Lab 06's
material. `gh project` has no REST endpoint, so anything you write there will
be GraphQL.

### 8. Save the board URL

Note that it is per-project, not per-repository.

## Success criteria

- The project exists under the organization.
- It has a single-select field carrying the four options (`Status`, edited in
  the web UI, or the `Stage` field you created), an `Iteration` field, and an
  `Estimate` field.
- At least one item is on the board.
- At least one card carries `Status` = `Done`, put there by the workflow rather
  than by your hand.

## What this solves

_Visibility._ "Who is doing what, by when" without asking in standup — and the
board is _derived_ from issues and pull requests, so it cannot drift out of
sync the way a spreadsheet does.

## Enterprise reality

GHE adds **organization-level** Projects that aggregate across every
repository in the organization — the actual answer to "our four teams each have
their own board".

## Resume point

The commit you started this lab from:

```
4fe47167e36a42b10369361a73d7d7b5b8a0b264
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
