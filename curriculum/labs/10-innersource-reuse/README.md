# Lab 10 — InnerSource: reuse across teams

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _The tax table lives in this service's `src/domain/tax.ts` — in the
lab repository, which belongs to another team. `web-app` needs it, and
duplicating it is forbidden. You are not on that team. What now?_

**Estimated time:** 60 minutes
**Prerequisites:** Lab 09

## What you will practise

- **Searching before you build.** The code you need probably already exists,
  somewhere you have not looked.
- **Contributing upward.** The move is not to copy the implementation; it is to
  propose the change in the repository that owns it.
- **The propose-then-contribute norm.** An issue in the source repository before
  a pull request in the consumer.
- **Publishing, not copying.** A shared package keeps the shared code shared.

> **Note.** This lab's verifier reads one file from your **working tree**
> (`docs/api/shared-tax-table.md`), so run it from the repository root.

## Tasks

### 1. Search before you build

```bash
gh search code "taxRateBps" --owner "$ORG"
gh search repos "tax" --owner "$ORG"
```

Record the search you ran and what you found. The hit is the _lab repository's
own_ `src/domain/tax.ts` — the implementation lives in another team's
repository, and the InnerSource move is to _contribute it upstream_ rather than
to copy it.

In a real enterprise this is why _Internal Repositories_ — org-wide read access
to every repository — exists.

### 2. Propose, then contribute

Open an issue in the source repository proposing the change, not a surprise
pull request. Link it to the consuming repository's issue. This is the
InnerSource courtesy norm.

### 3. Open a cross-repository pull request

Both repositories are in the same organization and you have push access to
both, so GitHub allows it:

```bash
# Clone the source repository first - it is a different repository from the
# one you are standing in. Then work on a branch of it.
# REPO_API is already "<owner>/<repo>" - never prefix a slug with $ORG.
# In the build tier $ORG is your own account, not the organization, and
# the URL below would 404.
git clone "https://github.com/${REPO_API}.git" ../platform-api
cd ../platform-api
git checkout -b feat/42-export-report
# ... create the shared module here, and commit it ...
git push "https://github.com/${REPO_API}.git" "feat/42-export-report:feat/42-export-report"
```

> **Why the obvious form does not work.** `git push "${ORG}:feat/42-export-report"`
> looks like a `remote:branch` pair, but git parses a repository argument
> containing a `:` as a **URL** — so it tries to resolve a host named after your
> organization and fails. Write the URL and the refspec separately, as above.

> And do not skip the clone: without it you are still standing in the lab
> repository, and pushing its working copy would publish the entire
> `orders-api` tree into `platform-api`.

`gh`'s `--head owner:branch` form is documented as unsupported when the owner
is an organization (cli/cli#10093), so that form cannot express this head at
all. Resolve both repositories by ID and use the mutation, which takes a
repository ID and is unambiguous.

Two things about the mutation, and both of them cost a rehearsal:

- **The base repository's field is `repositoryId`.** The other one is
  `headRepositoryId`. There is no `baseRepositoryId`: the API answers
  _"InputObject 'CreatePullRequestInput' doesn't accept argument
  'baseRepositoryId'"_.
- **The head repository has to be a fork of the base repository.** GitHub
  rejects a cross-repository pull request from a repository that is not: the
  REST API answers `field head, code invalid`, and the mutation answers
  _"Something went wrong while executing your query"_ — which is a
  spectacularly unhelpful error message for a missing fork.
  `setup.md` §3.1 creates `platform-api` as a fork of `web-app` for exactly
  this reason.

```bash
web_owner="${REPO_WEB_APP%%/*}"; web_name="${REPO_WEB_APP##*/}"
api_owner="${REPO_API%%/*}";     api_name="${REPO_API##*/}"
base_id="$(gh api graphql -f query='query($o:String!,$n:String!){repository(owner:$o,name:$n){id}}' \
  -f o="$web_owner" -f n="$web_name" --jq '.data.repository.id')"
head_id="$(gh api graphql -f query='query($o:String!,$n:String!){repository(owner:$o,name:$n){id}}' \
  -f o="$api_owner" -f n="$api_name" --jq '.data.repository.id')"
gh api graphql -f query='
  mutation($repositoryId:ID!,$headRepositoryId:ID!,$title:String!){
    createPullRequest(input:{repositoryId:$repositoryId,headRepositoryId:$headRepositoryId,
                              baseRefName:"main",headRefName:"feat/42-export-report",title:$title}){
      pullRequest{ url } } }' \
  -f repositoryId="$base_id" -f headRepositoryId="$head_id" \
  -f title="[Lab 10] Share the tax table across repositories"
```

Get the `team-core` reviewer to approve.

### 4. Publish for real consumption

Rather than copy-paste, publish the shared code so the consumer installs it.

**This lab requires Option A** — publish the shared package to GitHub
Packages (npm) and consume it from `web-app` with a version range. (Option B, a pnpm workspace
across both repositories, and Option C, a git submodule, are real InnerSource
patterns and worth a paragraph in the runbook — but the verifier checks for a
published package, so publish the package.)

Before publishing, extend the token: `gh auth refresh -s read:packages,write:packages`.
`GET /orgs/{org}/packages` answers 403 without `read:packages`, and the
verifier's `api()` helper swallows stderr, so a missing scope is
indistinguishable from an empty organization.

> **The scope names are `read:packages` and `write:packages`.** There is no
> scope called `packages`; `gh auth refresh -s packages` fails with
> `The scopes requested are invalid: packages. (invalid_scope)`. `read:packages`
> lists packages, `write:packages` publishes them, and the `repo` scope you
> already have does not cover either.

Prove the consumer installs and imports it, and that the build fails if the
dependency is wrong. Option A is what enterprises actually do, and it is the
version that keeps the shared code _shared_.

Commit the consumer's `package.json` and push it to `web-app`'s default branch:
the verifier reads the _committed_ file, not your working copy.

### 5. Produce the artifact

Write `docs/api/shared-tax-table.md` — the reference for the shared module — and
note how a consumer is expected to propose changes back upstream.

End with:

```
<!-- produced-by: Lab 10 — innersource-reuse -->
```

### 6. Reflect

Which of the repo-level rules would break if `platform-api` were in a different
organization? (Cross-repo pull requests, org-level rulesets, org Projects
aggregation, org Discussions.) That is exactly why enterprises keep everything
in one organization.

## Success criteria

- A pull request exists in `${REPO_WEB_APP}` whose head repository is
  `${REPO_API}`.
- The shared package was published and consumed.
- `docs/api/shared-tax-table.md` exists with a correct footer.

## What this solves

_Visibility + reuse._ Code stops being invisible across team boundaries, and the
cost of contributing upward becomes the same as contributing to your own team.

## Enterprise reality

GHE adds Internal Repositories (org-wide read, write only for the owning team)
and advanced visibility policies. The cross-repo pull request and the
shared-package publish are both real on the Free plan.

## Resume point

The commit you started this lab from:

```
6e9ec2a7d1553c77dfcf858669e9ec4047085be2
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
