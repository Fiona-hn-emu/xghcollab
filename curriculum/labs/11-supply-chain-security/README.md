# Lab 11 — Supply chain and secrets

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _Security review is a meeting on someone's calendar. Replace it
with something that runs on every commit._

**Estimated time:** 60 minutes
**Prerequisites:** Lab 10

## What you will practise

- **A scanner on every commit, not a meeting once a quarter.**
- **What the platform refuses to do for you.** Push protection blocks the
  mistake at the moment it is made.
- **The order of operations in an incident:** rotate first, then remove.
- **Why you run more than one engine.** Coverage differs, and a rule you write
  yourself catches what the built-ins miss.

> **Note.** This lab's verifier reads one file from your **working tree**
> (`docs/runbooks/security-incident.md`), so run it from the repository root.

## Tasks

### 1. Enable and run CodeQL

CodeQL for JavaScript/TypeScript is free on public repositories. Add
`.github/workflows/codeql.yml`:

```yaml
name: CodeQL
on:
  push:
    branches: [main]
  pull_request:
  schedule:
    - cron: '17 4 * * 1'
permissions:
  contents: read
  security-events: write
jobs:
  analyze:
    name: analyze
    runs-on: ubuntu-latest
    permissions:
      security-events: write
      packages: read
      actions: read
      contents: read
    steps:
      - uses: actions/checkout@v4
      - uses: github/codeql-action/init@v3
        with:
          languages: javascript-typescript
      - uses: github/codeql-action/autobuild@v3
      - uses: github/codeql-action/analyze@v3
```

Triage whatever it finds — in particular the **CSV-injection** flaw in
`src/application/exportReport.ts` — the seed's `toCsv` carried the flaw, and
Lab 01 copied the unsafe pattern into `exportOrderCsv`.

**If CodeQL does not flag it**, that is itself the lesson: coverage differs by
engine, which is why teams run more than one. Write the Semgrep rule in task 5
to catch it deterministically, and fix the flaw:

```ts
const RISKY_PREFIX = /^[=+\-@\t\r]/;
function csvCell(value: string): string {
  const safe = RISKY_PREFIX.test(value) ? `'${value}` : value;
  return /[",\n]/.test(safe) ? `"${safe.replace(/"/g, '""')}"` : safe;
}
```

Add a test that fails without the fix — a `customerId` of `=cmd|'/c calc'!A1`
and one of `Acme, Inc.`.

**And the test has to pass `pnpm typecheck`, because the pipeline you built
in Lab 06 runs it.** The repository's `tsconfig.json` sets
`noUncheckedIndexedAccess`, so `csv.split('\n')[1]` is `string | undefined`,
not `string` — and the natural way to read the second line of the export does
not compile:

```ts
const row = csv.split('\n')[1];
const cells = row.split(','); // TS18048: 'row' is possibly 'undefined'
```

Say what you mean instead of asserting it away:

```ts
const row = csv.split('\n')[1];
if (row === undefined) throw new Error('the export emitted no row');
const cells = row.split(',');
```

A test that does not compile is a broken gate, not a strict one. The pipeline
will tell you — `pnpm typecheck` before you push, so the pull request does
not go red on a line you could have caught locally.

`=`, `+`, `-` and `@` are the characters a spreadsheet evaluates as the start
of a formula. A leading **tab** or **carriage return** is a trigger as well:
the spreadsheet may skip the whitespace and then evaluate what follows. Guard
against all six — the verifier checks every one of them, against values it
generates itself, so it cannot be satisfied by a literal you happened to
choose.

### 2. Dependabot

Two different features share the name. Turn on **security alerts**:

```bash
gh api --method PUT repos/$REPO_SLUG/vulnerability-alerts
```

That surfaces the advisory on the pinned `minimist@1.2.5`; it does **not** open
version-update pull requests.

**Version updates** come from `.github/dependabot.yml`, which was seeded in
Task 2.2 — extend it with a weekly schedule and grouping rules, and make sure
the grouping produces the behaviour you want. The version-update pull request
for the outdated dependency comes from that file: `minimist` is a runtime
dependency, so it is not swallowed by the seeded `dev-dependencies` group.

Review the pull request, run it, merge it. One catch: the `pr-title` check on
`main` requires the lab convention, and Dependabot's own title does not match
it — retitle the pull request to `[Lab 11] Bump minimist from 1.2.5` (or
whatever version it targets) so the check goes green and the merge is allowed.

### 3. Secret scanning push protection — live

The credential is on the `lab/08-plant-secret` branch that Lab 08 left
unpushed. Push _that_ branch:

```bash
git switch lab/08-plant-secret
git push origin lab/08-plant-secret
```

**GitHub rejects the push.** This is the centrepiece of the lab: the policy
physically prevents the mistake, rather than a checklist reminding you not to
make it. The commit stays local; nothing is on the server.

Then replace the literal in `src/infra/config.ts` with a value read from the
environment, commit a `.env.example`, amend the local commit
(`git commit --amend`) — the branch has never been pushed, so nothing is being
rewritten on the server — and push again:

```bash
git push origin lab/08-plant-secret
```

If the push _succeeds_, the lab has failed — remove the string immediately and
report it.

### 4. Add `osv-scanner` and `gitleaks` to CI

Run them locally first:

```bash
osv-scanner scan source -r ./
gitleaks detect --source . --no-banner
```

Fix whatever they find.

### 5. Add a custom Semgrep rule

For something the built-in scanners do not cover — for example, "no `console.log`
left in `src/application/`":

```yaml
# .semgrep/no-console-in-application.yml
rules:
  - id: no-console-in-application
    message: console.log must not be used in application code.
    severity: ERROR
    languages: [typescript, javascript]
    paths:
      include:
        - 'src/application/**'
    pattern: console.log(...)
```

Run it. It will fire immediately on the seed's `console.log` in
`src/application/exportReport.ts` — that is the point of the exercise, and it
is also why you cannot simply commit the rule and walk away: the `verify` job
is a required status check on `main`, so a red Semgrep step blocks every pull
request that follows.

Remove the `console.log` (or, if it must stay, add a `// nosemgrep:ignore`
with a reason), then wire the rule into `ci.yml` and land the rule and the fix
in the same pull request, so `main` is green when you are done.

**The Semgrep step needs an `entrypoint`, because the image does not have
one.** `semgrep/semgrep` ships with no `ENTRYPOINT` and a `CMD` of
`["semgrep", "--help"]`. GitHub's `docker://` action passes `args` as the
container's **command**, so `args: scan --config .semgrep` replaces that
command with a bare `scan` — and the container dies before semgrep has
started:

```
OCI runtime create failed: runc create failed: unable to start container
process: error during container init: exec: "scan": executable file not
found in $PATH
```

The image's binary is on `$PATH` under the name `semgrep`, so the entrypoint
is **named**, not a path — `entrypoint: /semgrep` fails the same way:

```yaml
- name: Semgrep
  uses: docker://semgrep/semgrep:1.189.0
  with:
    entrypoint: semgrep
    args: scan --config .semgrep --error --quiet
```

The gitleaks and osv-scanner steps need no `entrypoint`, because those images
do have one. An image that has no entrypoint is the unusual case, and it is
worth knowing how to recognise it — `docker image inspect <image> --format
'{{json .Config.Entrypoint}}'` answers `null`.

`--error` is what makes a finding fail the step, and `--quiet` keeps the
output to the findings themselves. The rule fires on the seed's `console.log`
until you remove it, and the step reports it as blocking:

```
1 Code Finding
src/application/exportReport.ts
  ❯❯❱ semgrep.no-console-in-application
     ❰❰ Blocking ❱❱
     console.log must not be used in application code.
```

### 6. SBOM and provenance

Generate an SBOM with `syft` and attach it to the release:

```bash
syft dir:. -o spdx-json > sbom.spdx.json
```

Discuss what that gives an enterprise during an incident: "which of our
services contained this vulnerable version?" becomes a query.

### 7. Produce the artifact

Write `docs/runbooks/security-incident.md` — what you do when a secret _does_
leak. The order matters: **rotate first, then remove**, because assume it was
harvested.

End with:

```
<!-- produced-by: Lab 11 — supply-chain-security -->
```

### 8. Land it on `main`

Everything above has to be on `main` before the verifier can see it. Open one
pull request titled `[Lab 11] Harden the supply chain`, get the teammate's
approval (the `main` ruleset requires one approving review and the `verify` and
`pr-title` checks), and merge it.

The CSV fix and its test go in the same PR — a fix without a test is half a
fix.

## Success criteria

- The CodeQL workflow exists on `main`, and `ci.yml` there contains the
  `osv-scanner`, `gitleaks` and `semgrep` steps.
- A Dependabot pull request was merged.
- A `.semgrep/` rule file exists on `main`.
- Secret-scanning push protection is enabled.
- The CSV-injection flaw is fixed on `main` and covered by a test.
- `docs/runbooks/security-incident.md` exists with a correct footer.

## What this solves

_Enforceability_, in the dimension where "someone must remember" is most
dangerous.

## Enterprise reality

GHE adds the full GitHub Advanced Security suite, secret scanning across the
organization, dependency review on pull requests, push protection on private
repositories, immutable releases and artifact attestations.

## Resume point

The commit you started this lab from:

```
22014b634aed56601b56593223014a57fc520fc9
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
