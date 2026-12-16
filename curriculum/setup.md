> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Setup — provisioning the Northwind GitHub environment

Lab 00 is this document. Read it end to end before running anything: several
steps create things that are outward-facing (an organization, a second account,
three repositories) and one of them **moves this repository** into the new
organization.

Estimated time: 45 minutes.

---

## 0. Before you start — your machine

### 0.0 Claim your names

This curriculum is designed to be forked, so it never hard-codes your account or
your organization. Every name it uses is **derived from your GitHub account**,
because GitHub organization logins and usernames share one global namespace — a
fixed name could only ever belong to one person.

Source the environment file to resolve them:

```bash
source curriculum/scripts/env.sh || echo "env.sh failed - fix the error it printed before continuing"
```

It sets these, and you can override any of them by exporting first:

| Variable        | What it is                                           | Default                               |
| --------------- | ---------------------------------------------------- | ------------------------------------- |
| `GITHUB_USER`   | your GitHub account                                  | detected from the active `gh` session |
| `ORG_LOGIN`     | the organization you will create in §2               | `${GITHUB_USER:0:32}-emu`             |
| `TEACHME`       | the teammate simulator account you will create in §1 | `${GITHUB_USER:0:32}-mate`            |
| `REHEARSAL_ORG` | the throwaway organization the labs are rehearsed in | `${GITHUB_USER:0:29}-rehearsal`       |
| `REPO_SLUG`     | the repository the labs target                       | `${ORG_LOGIN}/xghcollab`              |
| `XGH_TIER`      | which environment is targeted                        | `learner`                             |

The bases are truncated so the suffix still fits inside GitHub's 39-character
limit, and a trailing hyphen is stripped because GitHub rejects two hyphens in
a row.

**The kit always runs as you.** `GITHUB_USER` is resolved once per shell and
then frozen, so switching `gh` to the teammate account does **not** change what
the labs target — they keep pointing at your own organization, which is what
you want. To act as the teammate for a single command, pass the teammate's
token instead of switching accounts:

```bash
GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr review <n> --approve --repo "$REPO_SLUG"
```

> **Resolve it in a shell where _you_ are the active account.** The freezing
> is per shell. A shell that sources `env.sh` while the teammate is the
> active `gh` account resolves `GITHUB_USER` to the teammate, and every
> name derived from it moves with it. §1 says more about this.

Check what you got:

```bash
echo "$GITHUB_USER  ->  $ORG_LOGIN  /  $TEACHME"
```

Expected: your own handle, then two names derived from it — for example
`ada  ->  ada-emu  /  ada-mate`.

> If you **forked** this repository, `GITHUB_USER` is _your_ handle, not the
> original author's — a fork does not carry the author's identity with it.
> Run `source curriculum/scripts/env.sh` again in every new terminal you use
> for the labs.

### 0.1 Fix the git transport (do this first)

Git over HTTPS fails intermittently on some corporate networks with:

```
fatal: unable to access 'https://github.com/...': OpenSSL SSL_read: Connection was reset
```

This is HTTP/2 negotiation, not a credential problem. Force HTTP/1.1:

```bash
git config --global http.version HTTP/1.1
git config --global http.postBuffer 524288000
```

Verify by running `git fetch origin` five times in a row — it should print
nothing at all each time.

### 0.2 Check your toolchain

```bash
node --version    # v24 or newer
pnpm --version    # 10 or newer
gh --version      # 2.x
gh auth status    # signed in, token scopes visible
docker --version  # needed only for `act` in Lab 06
bash --version    # Git Bash on Windows, or bash 4+ elsewhere
```

If `pnpm` is missing: `corepack enable && corepack prepare pnpm@10 --activate`.

**On Windows, every script in this curriculum is Bash.** Run them in the Git
Bash that ships with Git for Windows — not in PowerShell or Command Prompt.
Always invoke one as `bash curriculum/scripts/probe-capabilities.sh`; do not
rely on the executable bit, which git does not record on Windows, so
`./script.sh` works for one person and fails for the next. The full toolchain,
with a Windows install command for every entry, is in
`curriculum/toolchain.md`.

### 0.3 Give `gh` the scopes the labs need

`gh project` (Lab 03) needs the `project` scope. Without it:

```
error: your authentication token is missing required scopes [read:project]
```

Provisioning the organization needs `admin:org` as well — creating teams,
inviting the teammate, granting team access, and removing the organization in
the rehearsal are all organization-administration calls, and `read:org` is
read-only.

```bash
gh auth refresh -s project,admin:org
```

Re-check with `gh auth status`. The scope list should now include `project`
and `admin:org`.

> **Scopes are necessary but not sufficient.** You must also be the **owner**
> of the organization you are managing. The calls in §2 and §4 fail with a
> permission error if you are only a member of an organization someone else
> owns.

---

## 1. Create the teammate simulator account

**Why.** GitHub will not let you approve a pull request that you authored. Code
review, "request changes", code-owner enforcement and a multi-actor audit
trail all involve two parties. One account can describe them; only two can
perform them.

**Rules for this account.**

- Use an email address you control. Plus-addressing (`you+teammate@yourdomain`)
  works.
- Pick a handle that cannot be mistaken for a real person — not a real
  colleague's name. The default is derived from your own handle, so it cannot
  collide with anyone else's: `yourhandle-mate` (see `$TEACHME` in §0.0).
- Set the display name to `Alex (teammate simulator)` so every screenshot and
  review comment says what it is.
- Enable two-factor authentication.
- Keep it strictly for this training. GitHub's Terms of Service allow one
  personal account per person plus accounts for organizational and automation
  purposes; a clearly-labelled training simulator is the latter kind. **Read
  the current terms yourself before creating it** — they change, and this
  document is not legal advice.
- Never give it access to anything outside this organization.

**Create it:** <https://github.com/signup> — use the handle in `$TEACHME` from
§0.0.

Then give `gh` a second session:

```bash
gh auth login          # sign in as the teammate, in a second terminal
gh auth status         # both accounts listed
```

**Keep _your_ account active.** The kit always runs as _you_, so you should
never switch to the teammate account as a way of doing the labs — the labs
deliberately keep targeting your own organization. To act as the teammate for a
single command, pass their token instead:

```bash
GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr review <n> --approve --repo "$REPO_SLUG"
```

> This `GH_TOKEN=...` pattern is how a real service-account reviewer bot is
> wired. It is not a lab trick.

**But the active account still matters.** `gh auth switch --user "$TEACHME"`
is a legitimate thing to do while setting up — signing the teammate in can
leave _them_ active — and `gh api` and `gh auth refresh` both follow the
active account. If the teammate is active when a shell sources
`curriculum/scripts/env.sh`, then `GITHUB_USER` resolves to the teammate,
and every derived name moves with it:

| Variable        | Teammate active             | You active             |
| --------------- | --------------------------- | ---------------------- |
| `GITHUB_USER`   | `yourhandle-mate`           | `yourhandle`           |
| `TEACHME`       | `yourhandle-mate-mate`      | `yourhandle-mate`      |
| `ORG_LOGIN`     | `yourhandle-mate-emu`       | `yourhandle-emu`       |
| `REHEARSAL_ORG` | `yourhandle-mate-rehearsal` | `yourhandle-rehearsal` |

Check it before you run anything, and switch back if it is wrong:

```bash
gh auth status                # "- Active account: true" marks the one in use
gh auth switch --user yourhandle
```

A `gh auth refresh` that fails with _"received credentials for X, did you
use the correct account in the browser?"_ means the browser was signed in as
one account while `gh` was refreshing the other.

**Also:** open a second browser profile (Chrome → Settings → Profiles → Add) and
sign the teammate in there. You need both sessions live at the same time to
play author and reviewer.

---

## 2. Create the organization and the teams

### 2.1 Create the organization

**GitHub does not expose organization creation on github.com.** There is no
`POST /orgs` in the REST API — the only route is `POST /admin/organizations`,
and its own documentation says it is "only available to authenticated site
administrators. Normal users will receive a `404` response." On github.com,
creating an organization is a browser flow.

Go to <https://github.com/organizations/new> and create it:

**First check the login is free.** GitHub organization logins and usernames
share one global namespace, so `<your-handle>-emu` can already belong to
someone else — and an organization you did not create is not yours to
administer:

```bash
if gh api "orgs/${ORG_LOGIN}" --jq .login >/dev/null 2>&1; then
  printf 'The organization login %s is already taken.\n' "$ORG_LOGIN" >&2
  printf 'Pick a different one: export ORG_LOGIN=<something-else>\n' >&2
  exit 1
fi
printf '%s is free.\n' "$ORG_LOGIN"
```

Nothing is printed if the name is taken — the check fails and stops.

- **Organization name:** anything — it is cosmetic.
- **Contact email:** an address you control.
- **Plan:** the Free plan.
- **Login:** it must be exactly `$ORG_LOGIN` from §0.0. If GitHub says the name
  is taken, pick another, then `export ORG_LOGIN=<something-else>` and
  re-source `env.sh` before continuing.

Then verify from the command line:

```bash
gh api "orgs/${ORG_LOGIN}" --jq .login
```

Expected: your organization login.

> **The login is global and permanent.** It is namespaced by your own account
> so that no two people running this curriculum can ask for the same one — but
> once claimed, that name belongs to you for good.

### 2.2 Create the three teams

```bash
gh api --method POST "orgs/${ORG_LOGIN}/teams" -f name=team-core \
  -f description='Core money logic' -f privacy=closed
gh api --method POST "orgs/${ORG_LOGIN}/teams" -f name=team-platform \
  -f description='Platform and APIs' -f privacy=closed
gh api --method POST "orgs/${ORG_LOGIN}/teams" -f name=team-web \
  -f description='Web clients' -f privacy=closed
```

### 2.3 Add the teammate to the organization

```bash
gh api --method PUT "orgs/${ORG_LOGIN}/memberships/${TEACHME}" --jq .state
```

Expected: `pending`.

> The endpoint is `/memberships/`, not `/members/`. `GET /orgs/{org}/members/{user}`
> is a _check_, not a read — `204 No Content` for a member, `404` for a
> non-member — so it never returns a membership object to read `.state` from.
> Worth knowing, because the two paths sit one word apart and the failure is
> silent: `--jq .state` on `/members/` prints nothing, or prints an error,
> and never `active`.

> If GitHub asks for two-factor authentication on the invitation, complete it —
> the invitation is not usable until you do.

**The teammate must accept.** A membership stays `pending` until the invitee
accepts it in the browser, and a team membership cannot become `active` while
the organization membership is pending. As the teammate, open the invitation
email, accept it, and confirm:

```bash
gh api "orgs/${ORG_LOGIN}/memberships/${TEACHME}" --jq .state
```

Expected: `active`.

> The membership also has to be _visible_. An organization member who has kept
> their membership private does not appear in the member list, so
> `gh api "orgs/${ORG_LOGIN}/members" --jq '.[].login'` will not list them
> either — the `/memberships/` endpoint is the one that always answers.

### 2.4 Fill in the team topology

The three teams have deliberately **asymmetric** membership, so that Lab 00's
least-privilege drill and Lab 12's offboarding drill have something real to
operate on:

| Team            | Members              |
| --------------- | -------------------- |
| `team-core`     | you and the teammate |
| `team-platform` | you and the teammate |
| `team-web`      | the teammate         |

```bash
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_CORE}/memberships/${TEACHME}"
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_CORE}/memberships/${GITHUB_USER}"
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_PLATFORM}/memberships/${TEACHME}"
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_PLATFORM}/memberships/${GITHUB_USER}"
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_WEB}/memberships/${TEACHME}"
```

> **Why the teammate is on two teams.** The asymmetry that matters is the
> _permission_, not the head count: the teammate inherits `push` on the lab
> repository through `team-core` and only `triage` on `web-app` through
> `team-web`, and Lab 00's drill and Lab 12's offboarding drill both turn on
> that difference.
>
> But a team that owns code must contain somebody other than you. Lab 07's
> `CODEOWNERS` names `team-platform` as the owner of most paths, and its gate
> refuses a pull request that only _you_ approved — so if `team-platform`
> held only you, that gate could never pass for a pull request you opened,
> and every pull request after Lab 07 would sit red for a reason the lab
> never explains.

**Then take yourself off `team-web`.** Creating a team adds you to it: the
endpoint that creates a team also makes the organization owner who created it
a **maintainer** of that team, whether or not you ask. So after §2.2 you are
on all three teams, and the table above is not yet true.

```bash
gh api --method DELETE "orgs/${ORG_LOGIN}/teams/${TEAM_WEB}/memberships/${GITHUB_USER}"
```

You keep every permission an organization owner has, so nothing is lost — but
`team-web` now holds only the teammate, which is the point: the drill in
§4.1 and the offboarding drill in Lab 12 both need a team that the learner
is _not_ on.

Verify each one — this endpoint returns the membership object, so `.state` is
readable:

```bash
for t in "$TEAM_CORE" "$TEAM_PLATFORM" "$TEAM_WEB"; do
  for u in "$GITHUB_USER" "$TEACHME"; do
    printf '%-16s %-20s ' "$t" "$u"
    gh api "orgs/${ORG_LOGIN}/teams/$t/memberships/$u" --jq .state 2>/dev/null || echo "-"
  done
done
```

Expected: `active` for the five pairs in the table above, and `-` for the
rest.

---

## 3. Create the sibling repositories and move this repository in

### 3.1 Create the three sibling repositories

```bash
gh repo create "${ORG_LOGIN}/web-app"      --public --add-readme
gh repo create "${ORG_LOGIN}/shared-lib"   --public --add-readme

# platform-api is a FORK of web-app, and it has to be.
#
# A pull request whose head lives in another repository is only possible
# when that repository is a fork of the repository the pull request targets.
# GitHub rejects every other cross-repository pull request - the REST API
# answers `field head, code invalid`, and the GraphQL mutation answers
# "Something went wrong while executing your query". Lab 10 needs that pull
# request, so the topology needs the fork.
gh api --method POST "repos/${ORG_LOGIN}/web-app/forks" \
  -f organization="${ORG_LOGIN}" -f name="platform-api" --jq .full_name

# A fork starts with issues switched off, and Lab 10 proposes the change in
# an issue before opening the pull request. Turn them on.
gh api --method PATCH "repos/${ORG_LOGIN}/platform-api" -F has_issues=true --jq .full_name
```

Lab 10 builds a shared tax-table module in `platform-api` and consumes it from
`web-app`. You will write that module yourself in Lab 10 — these repositories
start empty on purpose.

### 3.2 Move this repository into the organization

**This is the step that makes the rest of the curriculum real.** Three
capabilities in later labs are _impossible_ in a personal-account repository on
the Free plan:

1. **Restrict who can push** to a protected branch — available in public repos
   owned by a _GitHub Free organization_ only.
2. **Ruleset bypass lists** — "actors may only be added to bypass lists when
   the repository belongs to an organization."
3. **Team-based CODEOWNERS** — `@your-org/team-core` only resolves if the team
   is in the organization that owns the repository. In this run that is
   `@${ORG_LOGIN}/team-core`.

```bash
gh api --method POST "repos/${GITHUB_USER}/xghcollab/transfer" -f "new_owner=${ORG_LOGIN}"
git remote set-url origin "https://github.com/${REPO_SLUG}.git"
git fetch origin
```

GitHub permanently redirects the old URL, so any bookmark still works.

> **Reversible.** To move it back:
> `gh api --method POST repos/$ORG_LOGIN/xghcollab/transfer -f new_owner=$GITHUB_USER`

---

## 4. Grant the teams access

This has to happen **after** §3, because the repository must belong to the
organization before a team can be granted access to it. GitHub says so
explicitly: "The repository must be owned by the organization… You will get a
`422 Unprocessable Entity` status if you attempt to add a repository to a team
that is not owned by the organization."

```bash
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_CORE}/repos/${REPO_SLUG}" -f permission=push
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_PLATFORM}/repos/${REPO_SLUG}" -f permission=push
```

> The route is `/teams/{slug}/repos/{owner}/{repo}`. There is no `/pulls/`
> segment in the GitHub API path for this operation.

Verify:

```bash
gh api "orgs/${ORG_LOGIN}/teams/${TEAM_CORE}/repos" \
  --jq ".[] | select(.full_name == \"${REPO_SLUG}\") | .permissions"
```

Expected: an object with `"push": true`.

> Read it from the team's **repository list**, not from
> `GET /orgs/{org}/teams/{team_slug}/repos/{owner}/{repo}`. That path is a
> _check_, not a read: it answers `204 No Content` when the team has the
> repository, with no body at all, so `.permissions` from it prints nothing.
> The list endpoint returns the repository objects, and each one carries its
> own `permissions`.

### 4.1 Least-privilege drill

Access is granted deliberately, per team, and is auditable — not scattered
across twelve direct invitations. This drill proves the boundaries are real.

Give the teammate `Triage` on `web-app`:

```bash
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_WEB}/repos/${REPO_WEB_APP}" -f permission=triage
```

`team-core` already has `push` on the lab repository from §4, so the teammate
inherits `push` there.

Now **as the teammate**, attempt each of these and record what actually
happened — some will succeed and some will not, and which one is the lesson:

| #   | Attempt                             | Command                                                                                              |
| --- | ----------------------------------- | ---------------------------------------------------------------------------------------------------- |
| a   | push a branch to the lab repository | `git push origin lab/00-drill`                                                                       |
| b   | merge a pull request                | `gh pr merge <n> --repo "$REPO_SLUG" --admin --squash`                                               |
| c   | change repository settings          | `gh api --method PATCH "repos/${REPO_SLUG}" -F has_issues=false`                                     |
| d   | create a branch in `web-app`        | `gh api --method POST "repos/${REPO_WEB_APP}/git/refs" -f ref=refs/heads/lab/00-drill -f sha="$SHA"` |

Run them as the teammate without switching accounts:

```bash
export GH_TOKEN="$(gh auth token --user "$TEACHME")"
```

> **Three of the four need a little more than they say.**
>
> **(b) needs a pull request to exist.** A fresh environment has none, and
> the attempt fails with _"no pull requests found"_ — which is the CLI
> reporting an empty argument, not the platform refusing the teammate. So
> open one first, on the branch attempt (a) pushes:
>
> ```bash
> gh pr create --repo "$REPO_SLUG" --base main --head lab/00-drill \
>   --title "[Lab 00] least-privilege drill" --body "The drill branch."
> ```
>
> Open it as **you**, not as the teammate: the drill is testing the
> teammate's _merge_, not their pull request.
>
> **(b) needs a merge strategy.** `gh pr merge` prompts for one when it runs
> interactively, and refuses without one when it does not:
> `--merge, --rebase, or --squash required when not running interactively`.
> That is the CLI refusing to guess, not the API refusing the teammate, so
> without a strategy the attempt tests nothing at all.
>
> **(d) needs the SHA the new branch points at.** Creating a reference means
> creating a branch _at a commit_, so the request has to carry that commit:
>
> ```bash
> SHA="$(gh api "repos/${REPO_WEB_APP}/commits/main" --jq .sha)"
> gh api --method POST "repos/${REPO_WEB_APP}/git/refs" \
>   -f ref=refs/heads/lab/00-drill -f sha="$SHA"
> ```
>
> Without the SHA the request is rejected as malformed —
> `"sha" wasn't supplied` — whatever permissions the caller has. So the
> attempt would "fail" for a caller who is perfectly able to create the
> branch, and the lesson would be the wrong one.

Then write one paragraph in `docs/onboarding/01-first-week.md` recording what
each permission level could and could not do, and what surprised you.

---

## 5. Enable the repository features the labs use

```bash
# Discussions (Lab 02)
gh api --method PATCH "repos/${REPO_SLUG}" -F has_discussions=true

# Dependabot security alerts (Lab 11). This enables the vulnerability-alerts
# feed only - Dependabot's *version update* pull requests come from
# .github/dependabot.yml, which the kit already contains.
gh api --method PUT "repos/${REPO_SLUG}/vulnerability-alerts"
```

### 5.1 Create the labels the labs apply

Every lab labels its issue `lab:NN`, and both issue forms in
`.github/ISSUE_TEMPLATE/` ask for `needs-triage`. GitHub ships neither of
those: they have to be created, or the first lab stops at "label not found"
halfway through its second task.

```bash
for n in 00 01 02 03 04 05 06 07 08 09 10 11 12; do
  gh label create "lab:${n}" --repo "$REPO_SLUG" \
    --description "Lab ${n}" --color "0e8a16" 2>/dev/null || true
done

gh label create "needs-triage" --repo "$REPO_SLUG" \
  --description "Not yet triaged" --color "ededed" 2>/dev/null || true
```

`2>/dev/null || true` makes this re-runnable. `gh label create` exits non-zero
when the label already exists, and a setup step that breaks on the second run
is a setup step nobody runs twice.

> The `lab:` prefix is not decoration: `LAB_PREFIX` in
> `curriculum/scripts/env.sh` is `lab:`, and every verifier looks the issue up
> by that prefix. A lab that labels its issue `lab1` passes the eye and fails
> the verifier.

---

## 6. Personalise the templates

One file in this repository has to name your organization literally, because a
file committed to git cannot read a shell variable:
`.github/ISSUE_TEMPLATE/config.yml`. It ships with a `{{ORG_LOGIN}}` placeholder.
Substitute it once, now that you know your organization's login:

```bash
sed -i.bak -E "s#https://github\.com/[^/]+/xghcollab#https://github.com/${ORG_LOGIN}/xghcollab#g" .github/ISSUE_TEMPLATE/config.yml
rm .github/ISSUE_TEMPLATE/config.yml.bak
```

> The pattern matches **any** organization, not only the placeholder. The
> template may already name one: a fork of a repository that has been through
> §6 names the organization it was set up for, and a substitution that only
> looked for `{{ORG_LOGIN}}` would find nothing and leave the fork pointing
> at somebody else's organization. The verifier checks the name, so a
> template that names the wrong organization is caught rather than believed.

> `sed -i.bak`, not `sed -i` — BSD `sed`, the one macOS ships, cannot edit in
> place without the backup suffix. Delete the `.bak` afterwards.

Check it worked:

```bash
grep -n "github.com" .github/ISSUE_TEMPLATE/config.yml
```

Expected: two URLs, both naming your organization, and no `{{ORG_LOGIN}}` left.

Commit it — it belongs to Lab 00:

```bash
git add .github/ISSUE_TEMPLATE/config.yml
git commit -m "chore: personalise issue template links for this environment"
```

---

## 7. Probe what is actually available

```bash
bash curriculum/scripts/probe-capabilities.sh
```

Read the table. This is the _real_ plan matrix for your environment — not
what a blog post says. Write it down; Lab 12 turns it into
`curriculum/enterprise-mapping.md`.

---

## 8. Optional — Codespaces

If you have GitHub Codespaces enabled on your account, this repository now has
a `.devcontainer/`. Open a codespace and you get a provisioned Node 24
environment with `pnpm`, `gh` and Docker already installed — the same
environment every other engineer on the team would use.

Free tier: 120 core hours per month on a personal account.

---

## 9. Done — check your work

```bash
bash curriculum/labs/00-setup/verify.sh
```

All assertions must pass before you start Lab 01.

From here on, every command in this curriculum reads its target from
`env.sh`. If you open a new terminal, run `source curriculum/scripts/env.sh`
again before running a lab — and if it prints an error, fix that first. Every
lab reads the organization and repository names from it.
