#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# Check that every owning team/user of the paths a pull request changed has an
# approving review from someone other than the pull request author.
#
# Run in a checkout of the BASE branch so the script and the CODEOWNERS it
# reads cannot be edited by the pull request under test.
#
# Environment:
#   GH_TOKEN   token for repository API calls (the workflow's GITHUB_TOKEN)
#   ORG_TOKEN  token with read:org for the organisation team-members call
#   PR_NUMBER, PR_AUTHOR, ORG, REPO
set -euo pipefail

if [ -n "${PYTHON:-}" ]; then
  py="$PYTHON"
elif command -v python3 >/dev/null 2>&1; then
  py=python3
elif command -v python >/dev/null 2>&1; then
  py=python
else
  echo "check-codeowners: python3 is required" >&2
  exit 1
fi

exec "$py" - <<'PY'
import json
import os
import re
import subprocess
import sys


def fail(message: str) -> None:
    print(f"::error::{message}")
    print(message, file=sys.stderr)
    sys.exit(1)


def gh_api(endpoint: str, token: str | None = None):
    env = os.environ.copy()
    if token is not None:
        env["GH_TOKEN"] = token
    proc = subprocess.run(
        ["gh", "api", endpoint], capture_output=True, text=True, env=env
    )
    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout).strip()
        raise RuntimeError(f"gh api {endpoint} failed: {detail}")
    return json.loads(proc.stdout)


def compile_pattern(pattern: str) -> re.Pattern[str]:
    p = pattern
    anchored = p.startswith("/") or "/" in p
    if p.startswith("/"):
        p = p[1:]
    dir_only = p.endswith("/")
    if dir_only:
        p = p.rstrip("/")
    out = ""
    i = 0
    while i < len(p):
        c = p[i]
        if c == "*":
            if i + 1 < len(p) and p[i + 1] == "*":
                out += ".*"
                i += 2
                continue
            out += "[^/]*"
        elif c == "?":
            out += "[^/]"
        else:
            out += re.escape(c)
        i += 1
    body = out + "/.*" if dir_only else out
    regex = "^" + body + "$" if anchored else "(^|/)" + body + "$"
    return re.compile(regex)


repo = os.environ.get("REPO") or os.environ.get("GITHUB_REPOSITORY", "")
if not repo:
    fail("REPO is not set")
org = os.environ.get("ORG") or repo.split("/", 1)[0]
pr = os.environ.get("PR_NUMBER", "").strip()
author = os.environ.get("PR_AUTHOR", "").strip()
if not pr or not author:
    fail("PR_NUMBER and PR_AUTHOR are required")

codeowners_path = next(
    (
        p
        for p in (".github/CODEOWNERS", "docs/CODEOWNERS", "CODEOWNERS")
        if os.path.isfile(p)
    ),
    None,
)
if codeowners_path is None:
    fail("no CODEOWNERS file found on the checked-out base branch")

rules = []
with open(codeowners_path, encoding="utf-8") as fh:
    for raw in fh:
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        if len(parts) < 2:
            continue
        rules.append((compile_pattern(parts[0]), parts[1:]))

files = []
page = 1
while True:
    batch = gh_api(f"repos/{repo}/pulls/{pr}/files?per_page=100&page={page}")
    files.extend(item["filename"] for item in batch)
    if len(batch) < 100:
        break
    page += 1

if not files:
    print(f"PR #{pr} changes no files; nothing to check.")
    sys.exit(0)

required: dict[str, list[str]] = {}
for path in files:
    owners: list[str] = []
    for regex, rule_owners in rules:
        if regex.search(path):
            owners = rule_owners  # last match wins
    for owner in owners:
        required.setdefault(owner, []).append(path)

if not required:
    fail("no CODEOWNERS rule matched any changed file")

reviews = gh_api(f"repos/{repo}/pulls/{pr}/reviews?per_page=100")
latest_state: dict[str, str] = {}
for review in reviews:
    state = review.get("state")
    if state == "COMMENTED":
        continue
    login = (review.get("user") or {}).get("login")
    if login:
        latest_state[login] = state
approvers = {
    login
    for login, state in latest_state.items()
    if state == "APPROVED" and login != author
}

org_token = os.environ.get("ORG_TOKEN", "").strip()


def members_of(owner: str) -> set[str]:
    handle = owner.lstrip("@")
    if "/" in handle:
        owner_org, team = handle.split("/", 1)
        if owner_org.lower() != org.lower():
            fail(f"owner {owner} is not a team in the organization {org}")
        if not org_token:
            fail("ORG_TOKEN secret is missing; cannot read organization team membership")
        try:
            members = gh_api(
                f"orgs/{org}/teams/{team}/members?per_page=100", token=org_token
            )
        except Exception as exc:  # fail loudly, never as "nobody approved"
            fail(f"cannot read team {owner}: {exc}")
        return {member["login"] for member in members}
    return {handle}


print(f"PR #{pr} by {author}; changed files: {', '.join(files)}")
unmet: list[str] = []
for owner, paths in required.items():
    members = members_of(owner)
    approver = next((login for login in sorted(approvers) if login in members), None)
    if approver:
        print(f"OK   {owner}: approved by {approver} ({', '.join(paths)})")
    else:
        print(
            f"MISS {owner}: needs an approving review from a member other than "
            f"{author} for {', '.join(paths)} (members: "
            f"{', '.join(sorted(members)) or 'none'}; approvers: "
            f"{', '.join(sorted(approvers)) or 'none'})"
        )
        unmet.append(owner)

if unmet:
    fail("code owner approval missing for: " + ", ".join(unmet))

print("All changed paths have an approving code-owner review from someone other than the author.")
PY
