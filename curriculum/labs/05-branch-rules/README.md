# Lab 05 — Make the rules real

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _A senior engineer pushed straight to `main` last night and broke
the build. Make that impossible._

**Estimated time:** 60 minutes
**Prerequisites:** Lab 04

## What you will practise

- **Policy as code.** A rule that lives in a JSON file in the repository is
  reviewable in a diff, versioned, and applied identically to every repository.
- **Testing each wall.** A rule you have never tried to break is a rule you
  do not know works.
- **Aggregation, not priority.** When two rulesets apply to the same branch,
  the most restrictive one wins. A looser ruleset can never relax a stricter
  one — and that is exactly the trap Lab 09 opens at 23:40.
- **Where the platform stops, and what you write instead.**

> **Note.** This lab's verifier reads two files from your **working tree**
> (`curriculum/scripts/apply-rulesets.sh` and
> `docs/runbooks/branch-policy.md`), so run it from the repository root.

## Tasks

### 1. Write `.github/rulesets/main.json` — a ruleset as code

```json
{
  "name": "main-protection",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    {
      "type": "pull_request",
      "parameters": {
        "dismiss_stale_reviews_on_push": true,
        "require_code_owner_review": false,
        "require_last_push_approval": true,
        "required_approving_review_count": 1,
        "required_review_thread_resolution": true
      }
    },
    {
      "type": "required_status_checks",
      "parameters": {
        "required_status_checks": [
          { "context": "verify" },
          { "context": "pr-title" }
        ],
        "strict_required_status_checks_policy": false
      }
    },
    {
      "type": "commit_message_pattern",
      "parameters": {
        "name": "conventional-commits",
        "negate": false,
        "operator": "regex",
        "pattern": "^(feat|fix|refs|docs|test|chore|perf|ci)(\\(.+\\))?: .{1,72}$"
      }
    }
  ]
}
```

Version it in git: the policy is reviewable like any other artifact. Apply it:

```bash
gh api --method POST repos/$REPO_SLUG/rulesets --input .github/rulesets/main.json
```

> **The rule shapes are exact, and the API says so only in a union error.**
> If the API rejects the file with
> `Invalid property /rules/N: data matches no possible input`, the shape of
> rule `N` is wrong — GitHub matches the whole rule against a union of
> possible shapes, and a union failure names no field. Check it against the
> schema in the REST documentation for "Create a repository ruleset":
>
> - the `pull_request` rule requires **all five** of
>   `dismiss_stale_reviews_on_push`, `require_code_owner_review`,
>   `require_last_push_approval`, `required_approving_review_count` and
>   `required_review_thread_resolution`. The last three are the ones people
>   remember; the first two are the ones that are easy to leave out.
> - `required_status_checks` requires `required_status_checks` **and**
>   `strict_required_status_checks_policy`.
> - `allowed_merge_methods`, if you use it, is an **array**
>   (`["merge", "squash", "rebase"]`), not a pipe-separated string.
> - An `integration_id` on a required check is optional. Omit it. A `null`
>   is not an integer, and passing one is rejected.
>
> The API's message tells you the shape is wrong, not which key is missing.
> The documentation is the only place the shape is written down.

### 2. Test each wall

- `git push origin main` → rejected. Read the error; note the bypass hint.
- Attempt `git push --force origin main` → rejected by the `non_fast_forward`
  rule. (Attempt it on a scratch branch or in a throwaway clone; do not run it
  against the lab repository.)
- Delete a merged branch → rejected — but only for the branches this ruleset
  targets. The `deletion` rule is scoped to them, so deleting a _feature_
  branch is blocked by neither this ruleset nor branch protection. To delete
  the feature branch on merge, turn on the repository setting instead:

  ```bash
  gh api --method PATCH repos/$REPO_SLUG -F delete_branch_on_merge=true
  ```

- `gh pr merge <n> --admin` → **still rejected.** A ruleset applies to
  administrators too — there is no admin bypass on a ruleset. The only
  exemptions are the actors you list in `bypass_actors`, and that list is
  empty right now. Note the difference from classic branch protection, which
  has an "include administrators" toggle: there, `--admin` _would_ bypass the
  gate, and the bypass would be recorded in the audit log.
- Push a commit whose message does not match the pattern → rejected.

### 3. Restrict who can push

Rulesets cannot express "only these actors may push", so use branch protection
for that:

```bash
gh api --method PUT repos/$REPO_SLUG/branches/main/protection \
  --input .github/rulesets/main-branch-protection.json
```

with:

```json
{
  "required_status_checks": null,
  "enforce_admins": false,
  "required_pull_request_reviews": null,
  "restrictions": { "users": [], "teams": ["team-platform"], "apps": [] },
  "required_linear_history": false,
  "allow_force_pushes": false,
  "allow_deletions": false,
  "required_conversation_resolution": false
}
```

Then try to push as the teammate (who is in `team-core` only) → rejected.

**Notice why this works at all:** push restrictions work in public repos owned
by a _GitHub Free organization_. A personal-account repo on the Free plan cannot
do this. The org transfer in Lab 00 is what unlocked it.

### 4. Bypass lists

Add a bypass actor to the `main` ruleset's `bypass_actors`, then exercise the
bypass.

**A bypass actor cannot be a person.** GitHub accepts a repository role, an
organization admin, a **team**, or an app — and nothing else. Putting a
user's id in `bypass_actors` is rejected with `Invalid bypass actor`. So the
way to give one person a bypass is to give it to the **team they are in**:

```bash
TEAM_ID="$(gh api "orgs/${REHEARSAL_ORG}/teams/${TEAM_CORE}" --jq .id)"
gh api "repos/${REPO_SLUG}/rulesets/<ruleset-id>" > /tmp/ruleset.json
jq --argjson id "$TEAM_ID" \
  '.bypass_actors = [{"actor_id": $id, "actor_type": "Team"}]' /tmp/ruleset.json \
  > /tmp/ruleset-with-bypass.json
gh api --method PUT "repos/${REPO_SLUG}/rulesets/<ruleset-id>" \
  --input /tmp/ruleset-with-bypass.json
```

Put the team in, not the person — and keep the team small enough that "the
team can bypass" is still a meaningful statement about who can.

Note the docs rule: _actors may only be added to bypass lists when the
repository belongs to an organization_. Again, only possible because the repo is
in the org. **Every bypass is recorded** — Lab 12 will prove it.

### 5. The aggregation rule — the trap that costs you a 23:40 incident

Create `.github/rulesets/hotfix.json` targeting `hotfix/**` with looser
settings:

```json
{
  "name": "hotfix-track",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["refs/heads/hotfix/**"], "exclude": [] } },
  "rules": [{ "type": "non_fast_forward" }]
}
```

**Predict, then verify**, what happens to a PR from `hotfix/x` → `main`:

> A ruleset targeting `hotfix/**` governs pushes to the hotfix branch and PRs
> **into** hotfix branches. It does **not** relax the rules on `main`.
> Rulesets have no priority: all applicable rules aggregate, and **the most
> restrictive wins**. A looser ruleset can never relax a stricter one.

Lab 09 opens this exact trap at 23:40.

### 6. See the Enterprise wall

Try to create an org-wide ruleset:

```bash
gh api --method POST orgs/$ORG/rulesets --input .github/rulesets/main.json
```

Read the refusal. Org-wide rulesets are a Team/Enterprise feature. Then
demonstrate the pattern the Enterprise feature automates: one ruleset JSON,
applied to every repository by a script. Write
`curriculum/scripts/apply-rulesets.sh` that takes a ruleset file and a list of
repositories and applies it to each.

### 7. Contrast with branch protection

Read what rulesets do that branch protection cannot:

- pattern matching with `fnmatch`,
- multiple rulesets applying to the same branch simultaneously,
- commit-metadata rules,
- tiering enforcement on/off without deleting the ruleset.

(Only _one_ branch protection rule can apply at a time — that restriction does
not apply to rulesets.)

### 8. Produce the artifact

Write `docs/runbooks/branch-policy.md`: what the rules are, why they exist, who
may bypass them, and how to request an exception.

End with:

```
<!-- produced-by: Lab 05 — branch-rules -->
```

## Success criteria

- Two rulesets exist — one targeting the default branch, one targeting
  `hotfix/**`.
- The default-branch ruleset has a `pull_request` rule, a
  `required_status_checks` rule and a `commit_message_pattern` rule.
- Branch protection restricts pushes to `team-platform`.
- `curriculum/scripts/apply-rulesets.sh` exists.
- `docs/runbooks/branch-policy.md` exists with a correct footer.

## What this solves

_Enforceability._ "Don't push to `main`" stops being a convention that breaks
under deadline pressure and becomes a platform rule that holds for everyone
equally.

## Enterprise reality

On GHE, org-wide rulesets can be made **required**, so a critical repository
cannot opt out. That is the platform-level "you cannot leave this policy
behind".

## Resume point

The commit you started this lab from:

```
1dda55693c4ea7e2762afb3721ea4270eb1cf7af
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
