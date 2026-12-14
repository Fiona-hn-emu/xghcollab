> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 10

Three levels. Read one, try again, read the next. None of them is the answer.

1. _Level 1 — Where to start:_ `gh search code taxRateBps --owner $ORG` searches
   across every repository in the organization. It needs `read:org`, which your
   token has.

2. _Level 2 — The specific bit you are stuck on:_ Push the branch to the source
   repository first, and write the URL and the refspec separately — git reads a
   repository argument containing a `:` as a URL, so
   `git push ${ORG}:feat/42-export-report` cannot work:
   `git push "https://github.com/${REPO_API}.git" "feat/42-export-report:feat/42-export-report"`.
   Then open the cross-repository pull request. `gh pr create --head owner:branch`
   is documented as unsupported when the owner is an organization
   (cli/cli#10093), and `platform-api` is a sibling repository rather than a
   fork of `web-app` — so resolve both repositories by ID and use the GraphQL
   mutation shown in the README.

3. _Level 3 — The check that will tell you you are done:_ To publish to GitHub
   Packages: add `.npmrc` with
   `//npm.pkg.github.com/:_authToken=${NODE_AUTH_TOKEN}`, set
   `publishConfig.registry`, and create a package-scoped token.
