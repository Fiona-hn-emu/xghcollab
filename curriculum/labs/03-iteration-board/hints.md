> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 03

Three levels. Read one, try again, read the next. None of them is the answer.

## Level 1 — Where to start

`gh auth refresh -s project` opens a browser window; approve the extra scopes
there. It is not a no-op — without it every `gh project` command fails with
`missing required scopes [read:project]`.

## Level 2 — The specific bit you are stuck on

The item is identified by its **URL**, not by its issue number:

```bash
gh project item-add <project-number> --owner "$ORG" \
  --url "https://github.com/${REPO_SLUG}/issues/<n>"
```

The positional argument is the _project_ number — check `gh project list` for
it.

And `gh project field-list <number> --owner "$ORG" --format json` shows the
field IDs you need for `item-edit --field-id`, and the options of the built-in
`Status` field — that is the field to edit in the web UI if you want to add
`In Review`.

## Level 3 — The check that will tell you you are done

The automation is already on. Open the project's ⋮ menu → **Workflows**:
GitHub switches on **Item closed** and **Pull request merged** when a board is
created, and both set `Status` to `Done`. You do not have to configure
anything — you have to _watch_ it: add an issue to the board, close the issue,
and the card moves on its own. The verifier reads the card's status back off
the board, so it sees the same thing you do.
