> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 05

Three levels. Read one, try again, read the next. None of them is the answer.

## Level 1 — Where to start

`gh api --method POST repos/$REPO_SLUG/rulesets --input <file>` — the body is
the file contents verbatim, no wrapper. Use `--jq '.id'` to find what you
created and `gh api --method DELETE repos/$REPO_SLUG/rulesets/<id>` to remove
it.

## Level 2 — The specific bit you are stuck on

If `git push origin main` is _not_ rejected, the ruleset did not apply. Check:

```bash
gh api repos/$REPO_SLUG/rulesets --jq '.[] | {name,enforcement,conditions}'
```

`enforcement` must be `active` and the condition must include
`~DEFAULT_BRANCH`.

And the bypass list lives in the ruleset body:

```json
"bypass_actors": [{"actor_id": <user id>, "actor_type": "User", "bypass_mode": "pull_request"}]
```

Get the user's id from `gh api users/$TEACHME --jq .id`. Use `User`, not
`Team`: a team bypass grants the whole team direct push, which would defeat
the "push to main → rejected" wall you are about to hit. Use
`bypass_mode: pull_request` so the bypass is a recorded merge rather than a
direct push.

## Level 3 — The check that will tell you you are done

Changing a ruleset is a read-modify-write, not a patch. `PUT
repos/$REPO_SLUG/rulesets/<id>` replaces the _whole_ body, so fetch it first:

```bash
gh api repos/$REPO_SLUG/rulesets/<id> > current.json
```

edit `current.json`, then

```bash
gh api --method PUT repos/$REPO_SLUG/rulesets/<id> --input current.json
```

Sending only the part you changed silently drops the rules you did not mention.
