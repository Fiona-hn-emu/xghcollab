> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Portability

This kit is meant to be forked. It runs on your machine, under your GitHub
account, in whatever folder you cloned it into. Five rules keep that true.

## 1. Your GitHub identity is resolved, never written down

`curriculum/scripts/env.sh` asks `gh` who you are and derives everything else
from the answer:

| Variable        | Meaning                                   | Default                               |
| --------------- | ----------------------------------------- | ------------------------------------- |
| `GITHUB_USER`   | your GitHub account                       | detected from the active `gh` session |
| `ORG_LOGIN`     | the organization the current tier targets | `${GITHUB_USER:0:32}-emu`             |
| `TEACHME`       | the teammate simulator account            | `${GITHUB_USER:0:32}-mate`            |
| `REHEARSAL_ORG` | the throwaway rehearsal organization      | `${GITHUB_USER:0:29}-rehearsal`       |
| `REPO_SLUG`     | the repository the labs target            | `${ORG_LOGIN}/xghcollab`              |
| `XGH_TIER`      | which environment is targeted             | `learner` (also `build`, `rehearsal`) |

**Why the names are derived rather than fixed.** GitHub organization logins and
usernames share a single global namespace. If this curriculum hard-coded
`xghcollab-emu`, exactly one person on earth could ever use it — everyone else
would fail at Lab 00 with a name-taken error. Deriving the names from your
account makes a collision very unlikely, and means a fork works with no edit at
all.

It does not make one impossible. Someone else can already hold
`<your-handle>-emu`, and an organization login you did not create is not yours
to administer. So the kit checks before it acts: if the organization exists and
you are not an admin of it, `env.sh` refuses to start and tells you to pick a
different handle. `setup.md` §2.1 makes the same check before you open the
browser.

**Why the bases are truncated.** GitHub organization logins and usernames are at
most 39 characters, so each base is cut to leave room for its suffix — 32 for
`-emu` (36 characters) and `-mate` (37), 29 for `-rehearsal` (39). A trailing
hyphen is then stripped, because GitHub rejects two hyphens in a row.

To pin your identity for a whole terminal session and skip the lookup:

```bash
export GITHUB_USER="$(gh api user --jq .login)"
```

**The kit always runs as you.** `GITHUB_USER` is resolved once per shell and
then frozen, so `gh auth switch --user "$TEACHME"` does **not** change what the
labs target — they keep pointing at your own organization, which is what you
want. To act as the teammate for a single command, do not switch accounts: pass
the teammate's token instead.

```bash
GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr review <n> --approve --repo "$REPO_SLUG"
```

> **Resolve it in a shell where _you_ are the active account.** The freezing
> is per shell. A shell that sources `env.sh` while the teammate is the active
> `gh` account resolves `GITHUB_USER` to the teammate, and every name derived
> from it moves with it — `TEACHME` becomes `yourhandle-mate-mate`, and both
> organizations are created under the wrong login. `gh api` and
> `gh auth refresh` follow the active account too.

**Which environment is targeted.** `XGH_TIER` picks the organization and the
repository; every other name is derived from those two, so one switch retargets
the whole kit:

| Tier                | Targets                                              |
| ------------------- | ---------------------------------------------------- |
| `learner` (default) | the emulated organization you create in Lab 00       |
| `build`             | this repository, wherever you cloned it              |
| `rehearsal`         | the throwaway organization the labs are rehearsed in |

```bash
XGH_TIER=rehearsal bash curriculum/labs/verify-all.sh
```

Changing the tier in a shell that has already sourced `env.sh` works too —
source it again after the change:

```bash
export XGH_TIER=rehearsal
source curriculum/scripts/env.sh
```

`env.sh` remembers the tier it last applied, and re-derives the organization
and the repository when the tier changes. It has to: `:=` only fills a name
that is unset, so without that step the second source would keep the first
one's values and the switch would appear to work — every command would
succeed, against the wrong organization.

## 2. Local paths are found, never assumed

Never write an absolute path into a script or a document. Find the repository
root at run time:

```bash
git rev-parse --show-toplevel
```

Scripts locate themselves the same way:

```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
```

## 3. Static files that must name the organization use a placeholder

A file committed to the repository cannot read a shell variable. Every such file
carries a `{{ORG_LOGIN}}` placeholder instead of a literal, and the value is
substituted once:

| File                                | Written by         | Placeholder substituted                 |
| ----------------------------------- | ------------------ | --------------------------------------- |
| `.github/ISSUE_TEMPLATE/config.yml` | the kit (Task 2.2) | `curriculum/setup.md` §6, during Lab 00 |
| `.github/CODEOWNERS`                | you, in Lab 07     | you, when you write the file            |

If you add a file that must name the organization, give it the same
placeholder — never a literal login.

## 4. Every script is Bash, and runs under Git Bash on Windows

`curriculum/scripts/*.sh` and every lab's `verify.sh` are Bash 4 scripts. On
Windows they run in the Git Bash that ships with Git for Windows. Two rules
follow, and both are Windows-specific failure modes:

- **Invoke them as `bash path/to/script.sh`.** Do not rely on the executable
  bit: git does not record it on Windows, so `./script.sh` works for one person
  and fails for the next.
- **Keep line endings LF.** A CRLF shebang makes bash fail with
  `\r: command not found`. The repository's `.gitattributes` enforces this.

## 5. The toolchain is stated, and the shell is part of it

`curriculum/toolchain.md` lists every tool with a Windows install command. Git
for Windows (Git Bash), Node 24 and pnpm 10 are **required** — the labs cannot
run without them. Nothing in the kit needs WSL, and nothing in it needs a
Linux container.

## Running this on another machine

1. Install the toolchain — `curriculum/toolchain.md`.
2. Clone the repository anywhere you like.
3. `gh auth login`, once, as yourself.
4. `export GITHUB_USER="$(gh api user --jq .login)"`.
5. `bash curriculum/scripts/probe-capabilities.sh`.

Nothing else changes. The labs, the verification scripts and the runbooks all
read their targets from `env.sh`.
