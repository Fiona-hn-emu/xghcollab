> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 06

Three levels. Read one, try again, read the next. None of them is the answer.

1. _Level 1 — Where to start:_ The merge box on the pull request page lists
   every check the base branch is waiting for. Copy the job names from there —
   they are the exact contexts the ruleset needs.

2. _Level 2 — The specific bit you are stuck on:_ `act -l` lists the jobs in
   the workflow. `act -j verify` runs one. On Windows, `act` needs
   `-P ubuntu-latest=nektos/act-environments-ubuntu:24.04`.

3. _Level 3 — The check that will tell you you are done:_ If a pull request
   becomes unmergeable with _"Expected — Waiting for status to be reported"_, a
   required check is not being reported under the name the ruleset expects.
   Compare the ruleset's `required_status_checks[].context` with the job names.
