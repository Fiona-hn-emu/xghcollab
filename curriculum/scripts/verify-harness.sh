#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
# Shared assertion harness. Every lab's verify.sh sources this.
# Exposes: ok bad check check_contains finish
# Sets:    VERIFY_PASSED VERIFY_FAILED

VERIFY_PASSED=0
VERIFY_FAILED=0

# jq_lines <jq arguments...> — jq with CRLF line endings removed.
#
# The jq binary for Windows writes its output with CRLF endings, because
# stdout is in text mode there. Bash's command substitution strips the
# trailing CRLF, so a SINGLE value looks clean — which is exactly what makes
# this bug hard to see. Every value before the last keeps its carriage
# return, and a pull request number with a carriage return in it is not a
# pull request number: it goes into an API URL, and gh refuses a URL with a
# control character in it ("invalid control character in URL"). The request
# then asks for a resource that does not exist, and the assertion reports
# that nothing was found.
#
# Use this wherever jq output is read line by line or iterated. On a platform
# whose jq writes LF this changes nothing.
jq_lines() {
  jq "$@" | tr -d '\r'
}

if [ -t 1 ]; then
  C_OK=$'\033[32m'; C_BAD=$'\033[31m'; C_OFF=$'\033[0m'
else
  C_OK=''; C_BAD=''; C_OFF=''
fi

ok()   { printf '  %sPASS%s  %s\n' "$C_OK"  "$C_OFF" "$1"; VERIFY_PASSED=$((VERIFY_PASSED + 1)); }
bad()  { printf '  %sFAIL%s  %s\n' "$C_BAD" "$C_OFF" "$1"; printf '        expected: %s\n' "$2"; printf '        actual:   %s\n' "$3"; VERIFY_FAILED=$((VERIFY_FAILED + 1)); }

# check <description> <expected> <actual>   (string equality)
check() {
  if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "$2" "$3"; fi
}

# check_contains <description> <needle> <haystack>
# An empty needle matches every haystack, so an assertion whose needle failed to
# compute would report PASS. An assertion that asserts nothing is worse than a
# missing one, so an empty needle is a failure in its own right.
check_contains() {
  if [ -z "$2" ]; then
    bad "$1" "a non-empty needle" "(the needle was empty)"
    return 1
  fi
  case "$3" in
    *"$2"*) ok "$1" ;;
    *)      bad "$1" "contains: $2" "$3"; return 1 ;;
  esac
}

finish() {
  printf '\n%s: %d passed, %d failed\n' "${1:-lab}" "$VERIFY_PASSED" "$VERIFY_FAILED"
  [ "$VERIFY_FAILED" -eq 0 ]
}
