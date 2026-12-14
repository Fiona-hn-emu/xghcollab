> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 07

Three levels. Read one, try again, read the next. None of them is the answer.

## Level 1 — Where to start

CODEOWNERS must be in `.github/CODEOWNERS`, `docs/CODEOWNERS` or the root
`CODEOWNERS`. Only `.github/CODEOWNERS` is versioned alongside everything else.

## Level 2 — The specific bit you are stuck on

A team handle must name your organization: `@your-org/team-core`. A file
committed to git cannot read a shell variable, so type your organization's
login literally — `source curriculum/scripts/env.sh` and then `echo $ORG_LOGIN`
gives it to you.

## Level 3 — The check that will tell you you are done

To prove which pattern wins, open a pull request that touches both
`/src/domain/` and `/docs/runbooks/` and look at the **Reviewers** box on the
pull request — GitHub shows the resolved owner.

The API for existing review requests:

```bash
gh api repos/$REPO_SLUG/pulls/<n>/requested_reviewers --jq '.users[].login, .teams[].slug'
```
