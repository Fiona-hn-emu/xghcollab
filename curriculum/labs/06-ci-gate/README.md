# Lab 06 — CI as the gate

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

**Scenario.** _Nobody should merge code that doesn't build, lint, test and scan
clean. Also: there's a test that fails only sometimes, and it has been eroding
trust in CI._

**Estimated time:** 60 minutes
**Prerequisites:** Lab 05

## What you will practise

- **Turning quality from a habit into a gate.** The check that runs "when
  someone remembers" is not a gate.
- **What a required check actually means** — including the footgun that blocks
  a pull request forever.
- **Reading a job name as an API.** The ruleset refers to checks by name, and
  the name GitHub reports is not always the name you wrote.
- **A flaky test is a bug**, not a nuisance.

> **Note.** This lab's verifier reads one file from your **working tree**
> (`docs/runbooks/flaky-test-triage.md`), so run it from the repository root.

## Tasks

### 1. Extend `.github/workflows/ci.yml` into the full pipeline

- A **matrix** over the Node versions the substrate supports.
  **The ruleset refers to a check by the name GitHub reports, and a matrix
  job's check is reported as `<name> (<values>)`.** A job named `verify` over
  a matrix of Node 24 and Node 25 reports **two** checks — `verify (24)` and
  `verify (25)` — and a static job name does not fold them into one check
  called `verify`. So the ruleset's required contexts are those two names. A
  required context of `verify` matches nothing: the pull request sits at
  "Expected — Waiting for status to be reported" forever, with nothing wrong
  with the code.
  **The versions have to be ones the project supports.** `package.json` says
  `engines.node: ">= 24"` and `.npmrc` sets `engine-strict=true`, so a leg
  on an older Node fails `pnpm install` before a single step runs. That is
  the engine check doing its job, not a CI problem — matrix over the
  versions the package declares, not over the versions you remember.
- **Coverage** with the thresholds from `vitest.config.ts`.
- `pnpm audit --audit-level=high`, tolerating the one advisory the seed plants
  on purpose (GHSA-xvch-5gv4-984h / CVE-2021-44906, `minimist@1.2.5`) — it is
  deliberately old so Lab 11 has a Dependabot pull request to open. Its
  severity is **critical**, so the gate really does trip on it. The exception
  lives in `pnpm-workspace.yaml`, in the `auditConfig.ignoreCves` list — a
  committed file, where a reviewer sees it in the diff, rather than a flag
  buried in this workflow. Every other advisory still fails the gate: add a
  second CVE to that list and the gate goes red again.
- A secret scan step.
  **Run the gitleaks CLI, not the gitleaks _action_.** The action
  (`gitleaks/gitleaks-action`) now asks for a paid licence key on any
  organisation-owned repository and fails with
  `missing gitleaks license. License key is required.` The CLI itself is
  free, so run it as a pinned container instead:
  ```yaml
  - name: Secret scan
    uses: docker://ghcr.io/gitleaks/gitleaks:v8.30.1
    with:
      args: dir --no-banner --redact --exit-code 1 .
  ```
  Put it **before** `pnpm install`: the scan reads the working tree, and
  after an install that tree holds `node_modules`, which is thousands of
  files of other people's code.
- A **job summary** step using `GITHUB_STEP_SUMMARY`.
- A **commitlint** step — Lab 01 tells the learner the message "will be
  enforced twice … by commitlint in CI from Lab 06", so CI has to run it.
  Check the commits in the **push's range** — `--from` the previous commit,
  `--to` the new one — not the whole branch, or the first commit in the
  repository's history fails it forever.

  On a pull request, the range is the pull request's own commits, and the
  base of that range is the **merge base** with the base branch:

  ```yaml
  - name: Lint the commit messages
    if: github.event_name != 'push'
    run: >
      pnpm exec commitlint
      --from "$(git merge-base origin/main HEAD)"
      --to "${{ github.event.pull_request.head.sha }}"
      --verbose
  ```

  > **Do not use `github.event.pull_request.base.sha` for the range.** It is
  > the base commit recorded when the pull request was last synchronized,
  > and it does not follow the base branch. A pull request whose base branch
  > has moved on since then is linted over a range that includes commits
  > nobody touched — and one old commit with a long header fails the build
  > for a change that did not cause it.

Give the jobs stable names — the merge gate refers to them by name.

### 2. Break it on purpose

Add a failing test, and a flaky test (one that depends on `Math.random()` or on
timing). Open a pull request. Watch the checks go red.

### 3. Wire the gate

Add the CI job names to the Lab 05 ruleset's `required_status_checks`. Observe
the merge button disabled with _"Expected — Waiting for status to be reported."_

### 4. Understand required-check semantics

Learn the classic footgun: a required check that is _never reported_ blocks
forever, while a check that is _skipped_ usually does not. Test both — rename a
job so the required context no longer matches, and watch the pull request
become permanently unmergeable. Then fix it.

### 5. Triage the flake

Diagnose it properly — a flaky test is a bug, not a nuisance. Fix it, and record
the diagnosis in `docs/runbooks/flaky-test-triage.md`:

```
<!-- produced-by: Lab 06 — ci-gate -->
```

### 6. Run it locally with `act`

```bash
act -j verify -P ubuntu-latest=nektos/act-environments-ubuntu:24.04
```

Note the Windows/Docker path-mapping caveats. `act` is for _debugging_; CI
remains the source of truth.

### 7. Lint the workflow itself

`actionlint` — see `curriculum/toolchain.md` for how to install it; the npm
package of that name has no binary. Fix what it finds.

Then:

```bash
uvx zizmor .github/workflows/
```

(or `pip install zizmor` then `zizmor`) — fix the security findings, notably
unpinned actions. Pin third-party actions to a commit SHA.

### 8. Commit hooks

Add `lefthook` so the same lint and format checks run before a commit, not only
in CI. Add `commitlint` so a non-conventional message fails locally.

### 9. Close the hole Lab 01 left

Lab 01 left an `any` in `exportOrderCsv`'s public signature, hidden behind an
`// eslint-disable-next-line @typescript-eslint/no-explicit-any` comment.
ESLint was happy — the comment told it to be. Nothing was watching.

Find it:

```bash
grep -rn "eslint-disable" src/
```

Replace the `any` with the type the function actually needs —
`{ placedFrom?: string; placedTo?: string }` — and delete the comment. The
shipped `console.log` in `toCsv` has one too; leave _that_ one alone, because
Lab 11 is built on it.

Then tighten the lint step:

```bash
eslint . --report-unused-disable-directives
```

This reports a disable comment that no longer suppresses anything. Read the
limit of that flag carefully, because it is the whole lesson: it catches a
disable comment that has become **stale**. A disable comment that is still
doing its job stays invisible to ESLint — which is exactly why the scanners
that do **not** honour disable comments exist. Semgrep is one of them, and it
arrives in Lab 11.

**A gate you can switch off from inside the code is not a gate.** The rule
this lab leaves you with is simple: no disable comments in application code.

## Success criteria

- `.github/workflows/ci.yml` on `main` contains a matrix, a coverage step, an
  audit step and a secret-scan step.
- The ruleset's `required_status_checks` lists the CI job contexts.
- A workflow run for `main` has concluded `success`.
- `docs/runbooks/flaky-test-triage.md` exists with a correct footer.

## What this solves

_Enforceability_, and the "nobody has to remember" pain point. Quality stops
depending on which developer happened to run the right commands.

## Enterprise reality

GHE adds larger runners, self-hosted runner fleets with custom labels and
autoscaling, Actions OIDC for short-lived cloud credentials, and required
workflows in rulesets.

## Resume point

The commit you started this lab from:

```
2909c5a325ebd3e9f49f915e24a069ab342b30a6
```

That is the tip of `main` when the kit was built. If you have already committed
anything for an earlier lab, record your own instead — `git rev-parse HEAD`,
run before you branched — and write it here. It is how you come back if you
get lost.
