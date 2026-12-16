#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
#
# check-push-protection.sh — is secret-scanning push protection actually on?
#
#   Usage: bash check-push-protection.sh <repo-slug>
#
#   Prints "enabled" and exits 0 when push protection is on.
#   Prints the reason and exits 1 otherwise.
#   Exits 2 when the probe could not be run at all.
#
# Why this does not read the API
#
#   GET /repos/{owner}/{repo} answers
#   .security_and_analysis.secret_scanning_push_protection.status = "disabled"
#   for a PUBLIC repository whose push protection is demonstrably on. That
#   field describes a toggle, and the toggle only exists for a private
#   repository with GitHub Advanced Security. A public repository is
#   protected on every push and has no toggle to report, so the field
#   answers "disabled" while the policy is working.
#
#   No other read-only endpoint describes it either. The organization audit
#   log is not available on a free plan. The secret-scanning alerts endpoint
#   answers 404 with "Secret scanning is disabled on this repository" — again
#   because there is no toggle, not because the policy is off.
#
#   So the probe measures the control itself. It offers the server a
#   fabricated credential — "sk_live_" and thirty-two random characters, which
#   is the shape GitHub recognises as a Stripe live key — and reads the
#   answer.
#
#   It offers it as a BLOB rather than as a push, because the blob endpoint
#   is where the server decides: push protection rejects the CONTENT, so
#   nothing is written to the repository and nothing has to be cleaned up
#   afterwards. A rejected blob is the evidence that the policy is on. If the
#   policy is off the blob is created — it is unreferenced, it carries no
#   real credential, and GitHub collects it.
#
#   The credential is fabricated per run. It is a key to nothing.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# The shared harness's `gh` retries a dropped connection and, crucially, keeps
# stderr: the answer to "is this a secret?" arrives there, and a helper that
# discards stderr turns a 422 into an empty string.
# shellcheck source=./verify-harness.sh
source "${SCRIPT_DIR}/verify-harness.sh" 2>/dev/null || true

REPO="${1:-}"
if [ -z "$REPO" ]; then
  echo "check-push-protection: usage: bash check-push-protection.sh <repo-slug>" >&2
  exit 2
fi

# Thirty-two random characters, hex-encoded so the value is unambiguous.
random_key="$(od -An -tx1 -N48 /dev/urandom 2>/dev/null | tr -d ' \r\n' | cut -c1-32)"
if [ -z "$random_key" ]; then
  echo "check-push-protection: the probe credential could not be generated" >&2
  exit 2
fi

# base64, without the line breaks: Git Bash's base64 wraps at 76 columns.
content="$(printf 'const CREDENTIAL = "sk_live_%s";\n' "$random_key" | base64 | tr -d '\r\n')"
if [ -z "$content" ]; then
  echo "check-push-protection: the probe credential could not be encoded" >&2
  exit 2
fi

out="$(gh api --method POST "repos/${REPO}/git/blobs" \
        -f content="$content" -f encoding=base64 2>&1)"
status=$?

if [ "$status" -eq 0 ]; then
  echo "the server ACCEPTED a fabricated credential - push protection is not on"
  exit 1
fi

if printf '%s' "$out" | grep -qiE 'secret detected|rule violations'; then
  echo "enabled"
  exit 0
fi

echo "the probe was not answered: $(printf '%s' "$out" | tr '\r\n' '  ' | cut -c1-200)"
exit 1
