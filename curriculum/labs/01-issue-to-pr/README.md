# Lab 01 — Issue → branch → pull request

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _The product manager files issue 'Export order report as CSV'.
Pick it up._

**Estimated time:** 60 minutes
**Prerequisites:** Lab 00

## What you will practise

- **One canonical entry point per unit of work.** The issue is where the work
  is described, argued about, and closed — not a chat message that nobody can
  find in six months.
- **A link the machine can follow.** `Fixes #42` is not a courtesy; it is what
  makes the chain requirement → code → closure queryable later.
- **Letting a template do the asking.** The form decides which questions you
  must answer before you start, so the review does not have to.
- **Leaving the right things alone.** Two flaws are planted in this lab on
  purpose. Part of the exercise is _not_ fixing them.

## Tasks

### 1. Open the issue from the template

`gh issue create --template feature_request.yml` is not a thing — use the web
UI, or `gh issue create` with a title and body that match the template's
fields:

```bash
gh issue create --repo "$REPO_SLUG" \
  --title "Export order report as CSV" \
  --body "..."
```

Every `gh` write names its target with `--repo "$REPO_SLUG"`. Never rely on an
inferred default.

The template is `.github/ISSUE_TEMPLATE/feature_request.yml`. It asks for four
things: the problem, the proposed behaviour, the acceptance criteria and the
alternatives you considered. Fill all four in.

Then answer this, out loud: **what does the template force you to supply that a
blank issue would not?** Hold on to that answer — it is what makes the
difference between a request and a task.

### 2. Label it, assign it, plan on it

Label the issue `enhancement` and `lab:01`, assign it to yourself, and comment
with your implementation plan.

The label is `enhancement` because `feature` — the name the design spec
originally used — is **not** one of GitHub's default labels, so it would have
to be created before it could be applied. `enhancement` ships by default.

`lab:01` does not ship by default either. Setup §5.1 creates it along with the
other lab labels; if you skipped setup, create it now:

```bash
gh label create "lab:01" --repo "$REPO_SLUG" \
  --description "Lab 01" --color "0e8a16" 2>/dev/null || true
```

`2>/dev/null || true` keeps it re-runnable — `gh label create` exits non-zero
when the label already exists.

### 3. Create the branch

```bash
git switch -c feat/42-export-report
```

Use the issue number in the branch name. Lab 07 makes CI enforce this
convention, so getting it right now is not optional politeness.

### 4. Implement the export

Extend `src/application/exportReport.ts` with

```ts
exportOrderCsv(orders: Order[], filter?: { placedFrom?: string; placedTo?: string }): string
```

which filters orders by `placedAt` and emits the same CSV shape as `toCsv`.

**Two things are planted here on purpose.**

1. Put an `any` in the public signature. ESLint's `no-explicit-any` rule is
   `error` in this repository, so silence it with a disable comment, the same
   way the shipped `console.log` in `toCsv` is silenced:

   ```ts
   // Deliberate. A loose type in a public signature is the kind of thing that
   // hides a real bug for a year. The disable comment below silences ESLint -
   // and the scanners do not honour eslint disable comments, so they still
   // find it. That is the lesson Lab 06 is built on.
   // eslint-disable-next-line @typescript-eslint/no-explicit-any
   export function exportOrderCsv(orders: Order[], filter?: { placedFrom?: any; placedTo?: string }): string {
   ```

   **Do not remove the disable comment yet.** The gate that finds this is
   built in Lab 06.

2. Leave the existing `toCsv` cell quoting exactly as it is. It does not
   quote or escape cells, and it does not neutralise a cell against
   spreadsheet formula injection. **Do not "fix it while you're in here."** Lab
   11 is where that gap becomes visible, and a curriculum with nothing left to
   find teaches nothing.

Add tests for the filtering and for the row shape. **Do not write a test for
cell quoting** — you have not implemented it yet, and Lab 11 is where that gap
becomes visible.

### 5. Commit with a Conventional Commit message

```bash
git commit -m "feat: export the order report as CSV"
```

It will be enforced twice before the curriculum is done: by `commitlint` in CI
from Lab 06, and by the platform itself from Lab 05 via a commit-message
ruleset. Anticipate it.

### 6. Push and open the pull request

```bash
git push -u origin feat/42-export-report

gh pr create --repo "$REPO_SLUG" \
  --base main \
  --head feat/42-export-report \
  --title "[Lab 01] Export order report as CSV" \
  --body-file <your-body>
```

Fill the pull request template — the repository has one at
`.github/PULL_REQUEST_TEMPLATE.md`. Reference the issue with `Fixes #<n>`.

Title the pull request `[Lab 01] Export order report as CSV`. The `pr-title`
workflow enforces this format, and a pull request that fails it cannot merge.

### 7. Merge it, and take the documentation with it

The export's API doc — `docs/api/orders-export.md`, ending with

```
<!-- produced-by: Lab 01 — issue-to-pr -->
```

— rides along **in the same pull request**, so it lands on `main` when the pull
request merges. A document written after the merge is a document nobody reads.

Merge the pull request once its checks are green.

## Success criteria

- An issue exists labelled `lab:01` and `enhancement`.
- A merged pull request closed it via `Fixes`.
- `src/application/exportReport.ts` exports `exportOrderCsv`.
- `docs/api/orders-export.md` is on `main` with a `produced-by: Lab 01` footer.

## What this solves

_Visibility._ One canonical entry point per unit of work; the link from
requirement → code → closure is machine-followable, which is what makes Lab
12's audit possible.

## Enterprise reality

On GHE, the pull request body auto-fills from the template, branch names are
validated against a naming convention, and required issue links can be
_enforced_ rather than conventional.

## Resume point

The commit you started this lab from:

```
48c5f0f1bf69c1dd77703ce416a70d6a907f097a
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
