> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Toolchain

Every lab in this curriculum is a set of commands you run and a verification
script that checks the result. This is the list of programs those commands
need, what each one is for, and what to do when you cannot install it.

**The shell is part of the toolchain.** Every `curriculum/scripts/*.sh` file and
every lab's `verify.sh` is a Bash 4 script, and it runs under the Git Bash that
ships with Git for Windows. Always invoke one as `bash path/to/script.sh` — do
not rely on the executable bit, which git does not record on Windows, so
`./script.sh` works for one person and fails for the next. Nothing in this kit
needs WSL and nothing needs a Linux container. For what else is portable, and
what is not, see [`PORTABILITY.md`](PORTABILITY.md).

## Required

Used by a lab. Without the tool, that lab is blocked.

| Tool                           | What it does                                                               | Lab    | Windows install                                                      | macOS/Linux install                                                  | Fallback                                                      |
| ------------------------------ | -------------------------------------------------------------------------- | ------ | -------------------------------------------------------------------- | -------------------------------------------------------------------- | ------------------------------------------------------------- |
| **Git for Windows (Git Bash)** | the shell every script in this kit runs under                              | all    | `winget install Git.Git`                                             | `brew install git`                                                   | run the kit in WSL2, or in the devcontainer                   |
| **Node.js 24**                 | the runtime the substrate is built on                                      | all    | `winget install OpenJS.NodeJS`                                       | `nvm install 24`                                                     | use the devcontainer (`.devcontainer/`)                       |
| **pnpm 10**                    | the package manager, and the lockfile's author                             | all    | `corepack enable && corepack prepare pnpm@10 --activate`             | `corepack enable && corepack prepare pnpm@10 --activate`             | `npm i -g pnpm@10`                                            |
| **jq**                         | extracts fields from the JSON `gh api` returns; every script depends on it | all    | `winget install jqlang.jq`                                           | `brew install jq`                                                    | use `gh --jq` instead of piping through jq                    |
| `gh`                           | the GitHub CLI — every API call in the kit goes through it                 | all    | `winget install GitHub.cli`                                          | `brew install gh`                                                    | the `gh` preinstalled in Codespaces, or in the devcontainer   |
| `act`                          | runs a GitHub Actions workflow locally                                     | 06     | `choco install act`                                                  | `brew install act`                                                   | read the workflow; debug in CI instead                        |
| `actionlint`                   | lints workflow YAML                                                        | 06, 08 | `go install github.com/rhysd/actionlint/cmd/actionlint@latest`       | `go install github.com/rhysd/actionlint/cmd/actionlint@latest`       | `docker run --rm -v "$PWD:/repo" rhysd/actionlint:latest`     |
| `zizmor`                       | lints GitHub Actions workflows for security mistakes                       | 06     | `pip install zizmor`                                                 | `pipx install zizmor`                                                | `uvx zizmor`                                                  |
| `gitleaks`                     | scans the history for secrets                                              | 11     | `choco install gitleaks`                                             | `brew install gitleaks`                                              | `docker run --rm -v "$PWD:/repo" zricethezav/gitleaks:latest` |
| `osv-scanner`                  | scans the dependency tree against the OSV database                         | 11     | `go install github.com/google/osv-scanner/v2/cmd/osv-scanner@latest` | `go install github.com/google/osv-scanner/v2/cmd/osv-scanner@latest` | `pnpm audit --audit-level=high`                               |
| `semgrep`                      | runs the custom rules Lab 11 writes                                        | 11     | `pip install semgrep`                                                | `pipx install semgrep`                                               | `docker run --rm -v "$PWD:/repo" semgrep/semgrep:latest`      |
| `lefthook`                     | runs the git hooks the way CI runs them                                    | 06     | `pnpm add -D lefthook`                                               | `pnpm add -D lefthook`                                               | git hooks via `core.hooksPath`                                |
| `commitlint`                   | enforces the conventional-commit rule                                      | 05, 06 | `pnpm add -D @commitlint/cli @commitlint/config-conventional`        | `pnpm add -D @commitlint/cli @commitlint/config-conventional`        | none needed — CI enforces it                                  |
| `changesets`                   | versions and changelogs the release                                        | 08     | `pnpm add -D @changesets/cli`                                        | `pnpm add -D @changesets/cli`                                        | tag releases by hand                                          |

### A note on `go install`

Two of the tools above are installed with `go install`, which writes the binary
to `$(go env GOPATH)/bin`. On Windows that is `%USERPROFILE%\go\bin`; on macOS
and Linux it is `$HOME/go/bin`. That directory has to be on your `PATH` — check
with `go env GOPATH` and add the `bin` directory to your shell profile. Never
hard-code the path: it depends on the account, not on the repository.

## Recommended

Not blocking, but each of these materially improves the lab it is used in.

| Tool                        | What it does                                                                                            | Lab                                 | Windows install                                                                                                           | macOS/Linux install     | Fallback                                                                 |
| --------------------------- | ------------------------------------------------------------------------------------------------------- | ----------------------------------- | ------------------------------------------------------------------------------------------------------------------------- | ----------------------- | ------------------------------------------------------------------------ |
| `syft`                      | generates a software bill of materials — the inventory of what went into a build                        | 11, for the SBOM step               | `winget install Anchore.Syft`                                                                                             | `brew install syft`     | `docker run --rm -v "$PWD:/repo" anchore/syft:latest dir:. -o spdx-json` |
| `cosign`                    | signs the artifacts a release publishes, so a consumer can verify where they came from                  | 08, 11                              | `winget install Sigstore.Cosign`                                                                                          | `brew install cosign`   | `docker run --rm -v "$PWD:/repo" gcr.io/projectsigstore/cosign:latest`   |
| `sops` + `age`              | encrypts a secret before it enters the repository, and decrypts it in CI                                | 11                                  | `winget install SecretsOPerationS.SOPS` and `winget install FiloSottile.age`                                              | `brew install sops age` | `docker run --rm -v "$PWD:/repo" getsops/sops:latest`                    |
| Renovate                    | opens the dependency-update pull requests for you, under a policy you configure in the repository       | 11, as an alternative to Dependabot | `npm i -g renovate`                                                                                                       | `npm i -g renovate`     | `docker run --rm -v "$PWD:/repo" renovate/renovate`                      |
| `delta`                     | renders a git diff with syntax highlighting, so a review is readable                                    | 04, 05                              | `winget install dandavison.delta`                                                                                         | `brew install delta`    | `cargo install git-delta`                                                |
| `bat`                       | `cat` with syntax highlighting and git integration                                                      | all                                 | `winget install sharkdp.bat`                                                                                              | `brew install bat`      | none needed — `cat` does the job                                         |
| `gh` extensions             | add terminal views over your pull requests, branches and contribution history                           | 03, 04                              | `gh extension install dlvhdr/gh-dash`, `gh extension install github/gh-skyline`, `gh extension install seachicken/gh-poi` | same                    | none needed — they are conveniences                                      |
| GitHub Codespaces           | a cloud development environment defined by `.devcontainer/`, so a new joiner starts from the same image | 00, optionally                      | `gh codespace create`                                                                                                     | same                    | open one in the browser                                                  |
| `gh` multi-account workflow | two accounts signed in at once, so one person can act as both the author and the reviewer               | 00                                  | `gh auth login` a second time                                                                                             | same                    | none needed — the labs need two actors                                   |

## Explore

Worth knowing about. None of them is used by a lab.

| Tool           | What it does                                                                                                               | Lab | Windows install                                              | macOS/Linux install             | Fallback                                                    |
| -------------- | -------------------------------------------------------------------------------------------------------------------------- | --- | ------------------------------------------------------------ | ------------------------------- | ----------------------------------------------------------- |
| Danger JS      | posts a summary comment on a pull request from rules you write — "this change touches the pricing module and adds no test" | —   | `gem install danger`                                         | `gem install danger`            | `docker run --rm danger/danger-js`                          |
| `jj` (Jujutsu) | a version control system with a different model: no staging area, one commit per change, undo by default                   | —   | `winget install jj-vcs.jj`                                   | `cargo install --locked jj-cli` | none needed                                                 |
| `kustomize`    | declares the deployment configuration as files that are applied, rather than edited by hand                                | 08  | `winget install Kubernetes.kustomize`                        | `brew install kustomize`        | `kubectl apply -f`                                          |
| `helm`         | packages and versions a Kubernetes chart — the deployment artifact as a release                                            | 08  | `winget install Helm.Helm`                                   | `brew install helm`             | `kubectl apply -f`                                          |
| SonarQube      | a self-hosted code quality and security analyser — the enterprise alternative to running every linter in CI                | —   | `docker run --rm -p 9000:9000 sonarqube/sonarqube-community` | same                            | none needed                                                 |
| `semgrep ci`   | runs Semgrep's rule set over the whole repository on a schedule, rather than only over the diff                            | 11  | already installed with `semgrep`                             | same                            | `docker run --rm -v "$PWD:/repo" semgrep/semgrep:latest ci` |

## Checking what you have

```bash
node --version    # v24 or newer
pnpm --version    # 10 or newer
gh --version      # 2.x
gh auth status    # signed in, scopes visible
jq --version
bash --version    # Git Bash on Windows, or bash 4+ elsewhere
```

`setup.md` §0.2 runs the same check, and §0.3 covers the `gh` scopes the labs
need. A tool that is missing from the list above does not stop the curriculum —
the **Required** table is the one that matters, and each row there carries a
fallback for when the install is not possible.
