> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 11

Three levels. Read one, try again, read the next. None of them is the answer.

1. _Level 1 — Where to start:_ Secret scanning push protection is already
   enabled on this repository — a public repository is protected on every
   push, and there is no setting to turn on. You do not have to turn
   anything on for the push to be blocked.

2. _Level 2 — The specific bit you are stuck on:_ CodeQL findings appear under
   **Security → Code scanning** on the repository, and in the pull request's
   Checks tab once the analysis completes.

3. _Level 3 — The check that will tell you you are done:_ Semgrep's rule id
   must be unique and the file must be under a directory semgrep scans.
   `semgrep --config .semgrep/ src/` runs only your rules.
