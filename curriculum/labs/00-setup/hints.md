> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Hints — Lab 00

Three levels. Read one, try again, read the next. None of them is the answer.

1. _Level 1 — Where to start:_ Everything you need is in `curriculum/setup.md`.
   Do section 0 first — §0.0 resolves the names your environment uses (your
   organization and your teammate are both derived from your own account), and
   the transport fix in §0.1 stops a confusing failure later.

2. _Level 2 — The specific bit you are stuck on:_ The transfer command is
   `gh api --method POST repos/$GITHUB_USER/xghcollab/transfer -f new_owner=$ORG_LOGIN`,
   and afterwards your local `origin` still points at the old URL until you run
   `git remote set-url`.

3. _Level 3 — The check that will tell you you are done:_ Run
   `bash curriculum/labs/00-setup/verify.sh`. Any line that says FAIL names
   exactly what is missing.
