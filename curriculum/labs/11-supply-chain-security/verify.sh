#!/usr/bin/env bash
# 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.
set -uo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../../scripts/verify-harness.sh"
source "${SCRIPT_DIR}/../../scripts/env.sh" || exit 1

api() { gh api "$@" 2>/dev/null; }

# 1. Push protection is on.
#
#    The API field .security_and_analysis.secret_scanning_push_protection.status
#    answers "disabled" for a PUBLIC repository whose push protection is
#    demonstrably on, so reading it measures the wrong thing — and no other
#    read-only endpoint describes it either: the organization audit log is not
#    available on a free plan, and the secret-scanning alerts endpoint answers
#    404 with "Secret scanning is disabled on this repository" while push
#    protection is still blocking the push.
#
#    So the check measures the control itself, the way the lab asks the
#    learner to: it offers the server a fabricated credential and reads the
#    answer. The check-push-protection.sh script does it, and it offers the
#    credential as a blob rather than as a push, so the server rejects the
#    content and nothing is written to the repository.
push_prot="$(bash "${SCRIPT_DIR}/../../scripts/check-push-protection.sh" "${REPO_SLUG}" 2>&1)"
check "secret-scanning push protection is enabled" "enabled" "$push_prot"

# 2. The CodeQL workflow exists on main. There is no security.yml: the
#    osv-scanner, gitleaks and semgrep steps live in ci.yml (see check 3).
for wf in codeql; do
  exists="$(api "repos/${REPO_SLUG}/contents/.github/workflows/${wf}.yml?ref=main" --jq '.sha' 2>/dev/null)"
  if [ -n "$exists" ]; then
    ok ".github/workflows/${wf}.yml exists on main"
  else
    bad ".github/workflows/${wf}.yml exists on main" "the file" "(not found)"
  fi
done

# 3. CI scans for secrets and dependencies
ci_content="$(api "repos/${REPO_SLUG}/contents/.github/workflows/ci.yml?ref=main" --jq '.content' 2>/dev/null | base64 -d 2>/dev/null)"
check_contains "CI contains an osv-scanner step" "osv-scanner" "$ci_content"
check_contains "CI contains a gitleaks step" "gitleaks" "$ci_content"
check_contains "CI contains a semgrep step" "semgrep" "$ci_content"

# 4. A semgrep rule file exists on main
semgrep_rules="$(api "repos/${REPO_SLUG}/contents/.semgrep?ref=main" --jq '.[].name' 2>/dev/null)"
if printf '%s' "$semgrep_rules" | grep -qE '\.ya?ml$'; then
  ok "a .semgrep rule file exists on main"
else
  bad "a .semgrep rule file exists on main" ".semgrep/*.yml on main" "(none found)"
fi

# 5. A Dependabot PR was merged
dependabot="$(api "repos/${REPO_SLUG}/pulls?state=closed&per_page=100" \
  | jq -r '.[] | select(.merged_at != null) | select(.user.login | test("dependabot")) | .number' | head -1)"
if [ -n "$dependabot" ]; then
  ok "a Dependabot pull request was merged (#${dependabot})"
else
  bad "a Dependabot pull request was merged" "one merged PR" "(none found)"
fi

# 6. The CSV flaw is fixed on main, and the fix is real.
#
# The other checks in this file read GitHub-side state. This one EXECUTES the
# production code. A grep cannot tell a working fix from dead code: a
# csvCell nobody calls, a risky-prefix regex nobody uses, and a test that
# asserts nothing all satisfy one. So the verifier owns the adversarial input
# and runs the real emitters against it.
#
# Two emitters, not one: toCsv is the seed's, and exportOrderCsv is the copy
# Lab 01 made of it. Both live in src/application/exportReport.ts and both
# carry the flaw, so a fix that reaches only one of them is not a fix.
#
# The code under test is main's, not the working tree's: the lab requires
# everything to be on main before the verifier can see it. main's src/ tree
# is fetched, mirrored into a scratch directory and run with the repo's own
# vitest, which is what resolves the ".js" import specifiers the source uses.
#
# Running fetched code is the point of the probe, and it crosses no privilege
# boundary: the code is the learner's own, in a repository the learner owns,
# executed on the learner's own machine. The verifier grants the learner
# nothing they did not already have - they can run that code directly. main
# is the trust boundary, exactly as it is for the repository's own CI, which
# executes the same code on every push.
probe_root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"

behaviour_ok=1
test_ok=1
behaviour_detail=""
test_detail=""

# The scratch directory lives inside the repository because vitest resolves
# "vitest" and the repo's node_modules from the importing file's directory
# upwards - a directory outside the tree cannot import them. mktemp -d
# creates it exclusively, so it can never be a pre-planted symlink, and the
# .gitignore rule keeps a leftover out of a commit.
#
# If mktemp fails, probe_dir is empty, and every path built from it would be
# absolute - the next write would land on /src/... instead of inside the
# repository. So the directory is checked before anything is written, and the
# probe fails closed.
probe_dir=""
probe_ready=0
if probe_dir="$(mktemp -d "${probe_root}/.lab11-verify-XXXXXX" 2>/dev/null)"; then
  if [ -n "$probe_dir" ] && [ -d "$probe_dir" ]; then
    probe_ready=1
  fi
fi
if [ "$probe_ready" -ne 1 ]; then
  probe_dir=""
  behaviour_ok=0
  test_ok=0
  behaviour_detail="the scratch directory could not be created under ${probe_root}"
  test_detail="the scratch directory could not be created under ${probe_root}"
fi

# jq_lines comes from verify-harness.sh: on Windows, jq writes CRLF, and a
# trailing \r inside a path or a number breaks the lookup that follows.

cleanup_probe() { [ -n "$probe_dir" ] && rm -rf -- "$probe_dir" 2>/dev/null; return 0; }
trap cleanup_probe EXIT

# 6a. Mirror main's src/ tree into the scratch directory.
tree_json="$(api "repos/${REPO_SLUG}/git/trees/main?recursive=1" 2>/dev/null)"
if [ "$probe_ready" -ne 1 ]; then
  # Already recorded above. Nothing may be written without a scratch
  # directory, so the tree is not fetched at all.
  :
elif [ -z "$tree_json" ]; then
  behaviour_ok=0; test_ok=0
  behaviour_detail="main's tree could not be read"
  test_detail="main's tree could not be read"
else
  if [ "$(printf '%s' "$tree_json" | jq_lines -r '.truncated // false' 2>/dev/null)" = "true" ]; then
    behaviour_ok=0; test_ok=0
    behaviour_detail="main's tree listing was truncated"
    test_detail="main's tree listing was truncated"
  else
    while IFS= read -r src_path; do
      [ -z "$src_path" ] && continue
      # Only a plain relative path is ever written. The listing is already
      # filtered to src/, but an absolute path or a parent-directory
      # component would escape the scratch directory, so both are refused.
      case "$src_path" in
        /*) continue ;;
      esac
      case "/${src_path}/" in
        */../*) continue ;;
      esac
      mkdir -p "$probe_dir/$(dirname "$src_path")"
      api "repos/${REPO_SLUG}/contents/${src_path}?ref=main" --jq '.content' 2>/dev/null \
        | base64 -d > "$probe_dir/${src_path}" 2>/dev/null
      [ -s "$probe_dir/${src_path}" ] || {
        behaviour_ok=0; test_ok=0
        behaviour_detail="${src_path} could not be fetched"
        test_detail="${src_path} could not be fetched"
      }
    done <<EOF
$(printf '%s' "$tree_json" | jq_lines -r '.tree[] | select(.type=="blob") | select(.path | startswith("src/")) | .path' 2>/dev/null)
EOF
  fi
fi

if [ "$behaviour_ok" -eq 1 ] && [ "$test_ok" -eq 1 ]; then
  # 6b. A fresh adversarial corpus for every run, so that a fix cannot be
  # written against four known strings. The prefixes are the ones the lab
  # teaches: a spreadsheet treats a cell that begins with =, +, - or @ as a
  # formula, and a leading tab or CR is a trigger too - the spreadsheet may
  # skip the whitespace and then evaluate what follows. The bodies are
  # random, so special-casing the exact strings does not work - only a
  # general prefix guard does.
  #
  # Tab and CR are control bytes, so they cannot be built out of hex and have
  # to be produced literally. An array, not a word list: a tab is IFS
  # whitespace and would be split away.
  corpus_json="[]"
  prefixes=('=' '+' '-' '@' "$(printf '\t')" "$(printf '\r')")
  for prefix in "${prefixes[@]}"; do
    body="$(od -An -tx1 -N6 /dev/urandom 2>/dev/null | tr -d ' \n')"
    [ -n "$body" ] || body="$$$(date +%s 2>/dev/null || echo 0)"
    corpus_json="$(jq_lines -n --arg p "${prefix}${body}" --argjson acc "$corpus_json" '$acc + [$p]' 2>/dev/null)"
  done
  if [ "$corpus_json" = "[]" ]; then
    behaviour_ok=0; test_ok=0
    behaviour_detail="the adversarial corpus could not be generated"
    test_detail="the adversarial corpus could not be generated"
  fi
fi

if [ "$behaviour_ok" -eq 1 ] && [ "$test_ok" -eq 1 ]; then
  # 6c. The verifier's own test. It imports both production emitters, feeds
  # them verifier-owned hostile values in every field of the order, and
  # asserts that no cell of the emitted row begins with a formula character
  # and that the row still has its seven columns.
  mkdir -p "$probe_dir/src/application"
  printf '%s\n' "$corpus_json" > "$probe_dir/src/application/lab11-payloads.json"

  # The list of the learner's own test files, so the probe does not have to
  # glob for them.
  test_files_json="$(jq_lines -c '[
      .tree[] | select(.type == "blob") | .path
      | select(startswith("src/")) | select(endswith(".test.ts"))
      | ltrimstr("src/")
    ]' <<< "$tree_json" 2>/dev/null)"
  [ -n "$test_files_json" ] || test_files_json="[]"
  printf '%s\n' "$test_files_json" > "$probe_dir/src/application/lab11-testfiles.json"

  cat > "$probe_dir/src/application/lab11-verify.test.ts" <<'LAB11_PROBE'
import { describe, expect, it } from 'vitest';
import * as report from './exportReport.js';
import corpus from './lab11-payloads.json';
import testFiles from './lab11-testfiles.json';
import ts from 'typescript';
import { readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import type { Order } from '../domain/order.js';

const PAYLOADS = corpus as string[];
const HERE = path.dirname(fileURLToPath(import.meta.url));
const SRC_ROOT = path.join(HERE, '..');

const base = {
  id: 'o-1',
  customerId: 'c-1',
  region: 'US-CA',
  placedAt: '2026-01-02T03:04:05.000Z',
  lines: [{ sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 }],
};

// Every string field of the order carries the payload, so every cell of the
// emitted row has to survive it - not just customer_id.
const hostile = (payload: string) =>
  ({
    ...base,
    id: payload,
    customerId: payload,
    region: payload,
    placedAt: payload,
    lines: [{ sku: payload, quantity: 2, unitPriceCents: 1_500 }],
  }) as unknown as Order;

// Split a CSV row into cells, honouring double quotes, so that a cell
// containing a comma is not mistaken for two cells.
const cells = (row: string): string[] => {
  const out: string[] = [];
  let cur = '';
  let quoted = false;
  for (let i = 0; i < row.length; i += 1) {
    const ch = row[i];
    if (quoted) {
      if (ch === '"') {
        if (row[i + 1] === '"') { cur += '"'; i += 1; } else { quoted = false; }
      } else { cur += ch; }
    } else if (ch === '"') { quoted = true; }
    else if (ch === ',') { out.push(cur); cur = ''; }
    else { cur += ch; }
  }
  out.push(cur);
  return out;
};

// Both emitters, when they exist. A missing export is reported by the check
// below rather than crashing the suite.
const emitters: Array<[string, (orders: Order[]) => string]> = [];
if (typeof report.toCsv === 'function') emitters.push(['toCsv', report.toCsv]);
if (typeof report.exportOrderCsv === 'function') {
  emitters.push(['exportOrderCsv', report.exportOrderCsv]);
}

// Which of the learner's own test cases could catch a regression?
//
// A grep cannot answer that: a formula-leading literal in a comment, in a
// skipped case or in an unrelated string would all satisfy one. So the test
// sources are parsed with the TypeScript AST, and a candidate is a test case
// that is active - not it.skip, not it.todo - calls a CSV emitter, and sits
// in a file that carries a formula-leading literal. The verifier then
// cross-references the candidate titles against the report, so a case that
// was skipped or that failed does not count.
const EMITTERS = new Set(['toCsv', 'exportOrderCsv']);
const RISKY = /^[=+\-@\t\r]/;

const riskyLiteral = (node: ts.Node): boolean => {
  if (ts.isStringLiteral(node)) return RISKY.test(node.text);
  if (ts.isNoSubstitutionTemplateLiteral(node)) return RISKY.test(node.text);
  if (ts.isTemplateExpression(node)) return RISKY.test(node.head.text);
  return false;
};

const scanTestFile = (file: string): string[] => {
  const ast = ts.createSourceFile(file, readFileSync(file, 'utf8'), ts.ScriptTarget.Latest, true);

  // Module-level constants that carry a formula-leading value. A test may
  // factor its payload into one, so a candidate counts if it uses such a
  // constant - but a literal that belongs to some other case does not
  // launder this case into a candidate.
  const riskyConsts = new Set<string>();
  const collect = (node: ts.Node): void => {
    if (ts.isVariableDeclaration(node) && node.initializer && riskyLiteral(node.initializer)) {
      if (ts.isIdentifier(node.name)) riskyConsts.add(node.name.text);
    }
    node.forEachChild(collect);
  };
  collect(ast);

  const titles: string[] = [];
  const visit = (node: ts.Node): void => {
    if (ts.isCallExpression(node) && node.arguments.length >= 2) {
      const callee = node.expression;
      const active = ts.isIdentifier(callee) && (callee.text === 'it' || callee.text === 'test');
      if (active && ts.isStringLiteral(node.arguments[0])) {
        let risky = false;
        let callsEmitter = false;
        const scan = (n: ts.Node): void => {
          if (riskyLiteral(n)) risky = true;
          if (ts.isIdentifier(n) && riskyConsts.has(n.text)) risky = true;
          if (
            ts.isCallExpression(n) &&
            ts.isIdentifier(n.expression) &&
            EMITTERS.has(n.expression.text)
          ) {
            callsEmitter = true;
          }
          n.forEachChild(scan);
        };
        scan(node.arguments[1]);
        if (risky && callsEmitter) titles.push(node.arguments[0].text);
      }
    }
    node.forEachChild(visit);
  };
  visit(ast);
  return titles;
};

const candidates: string[] = [];
for (const rel of testFiles as string[]) {
  candidates.push(...scanTestFile(path.join(SRC_ROOT, rel)));
}
writeFileSync(path.join(HERE, 'lab11-formula-tests.json'), JSON.stringify(candidates));

describe('the CSV export neutralises formula-leading values', () => {
  it('exports both CSV emitters', () => {
    expect(report.toCsv, 'toCsv is missing').toBeTypeOf('function');
    expect(
      report.exportOrderCsv,
      'exportOrderCsv is missing - Lab 01 has to come first',
    ).toBeTypeOf('function');
  });

  for (const [name, emit] of emitters) {
    for (const payload of PAYLOADS) {
      it(`${name} neutralises a value beginning with ${payload.charAt(0)}`, () => {
        const rows = emit([hostile(payload)]).split('\n');
        const row = rows[1];
        expect(row, `${name} emitted no row for a hostile order`).toBeDefined();
        const parsed = cells(row);
        expect(
          parsed,
          `${name} split a hostile row into ${parsed.length} cells`,
        ).toHaveLength(7);
        for (const cell of parsed) {
          expect(
            cell,
            `${name} emitted an unquoted formula cell: ${cell}`,
          ).not.toMatch(/^[=+\-@\t\r]/);
        }
      });
    }

    it(`${name} keeps a comma-bearing value in one cell`, () => {
      const row = emit([hostile('Acme, Inc.')]).split('\n')[1];
      expect(row, `${name} emitted no row`).toBeDefined();
      const parsed = cells(row);
      expect(
        parsed,
        `${name} split a comma-bearing row into ${parsed.length} cells`,
      ).toHaveLength(7);
      expect(parsed[1]).toContain('Acme, Inc.');
    });
  }
});
LAB11_PROBE

  # 6c. Run it, plus the learner's own exportReport test, with the repo's
  # vitest. The JSON reporter says how many cases each file actually ran.
  if [ ! -d "${probe_root}/node_modules" ]; then
    behaviour_ok=0; test_ok=0
    behaviour_detail="node_modules is missing - run pnpm install first"
    test_detail="node_modules is missing - run pnpm install first"
  else
    vitest_bin="${probe_root}/node_modules/.bin/vitest"
    [ -x "$vitest_bin" ] || vitest_bin="${probe_root}/node_modules/.bin/vitest.cmd"
    if [ ! -f "$vitest_bin" ]; then
      behaviour_ok=0; test_ok=0
      behaviour_detail="vitest is not installed - run pnpm install first"
      test_detail="vitest is not installed - run pnpm install first"
    elif ! (cd "$probe_root" && "$vitest_bin" run --root "$probe_dir" src \
             --reporter=json --outputFile=results.json) > "$probe_dir/run.log" 2>&1; then
      behaviour_ok=0; test_ok=0
      behaviour_detail="$(grep -m1 -E 'AssertionError|Error:' "$probe_dir/run.log" 2>/dev/null | head -c 200)"
      [ -n "$behaviour_detail" ] || behaviour_detail="the CSV export still emits a formula-leading cell"
      test_detail="the test run failed - see the output below"
    else
      # The learner's own regression test must exist, must be active, must
      # call a CSV emitter and must have passed. The probe parsed the test
      # sources with the TypeScript AST and wrote out the titles of the
      # candidates; a candidate that was skipped, or that failed, is not in
      # the passed list and does not count.
      formula_titles="$(jq_lines -c '.' "$probe_dir/src/application/lab11-formula-tests.json" 2>/dev/null || echo '[]')"
      passed_titles="$(jq_lines -c '[.testResults[] | .assertionResults[] | select(.status == "passed") | .title]' \
        "$probe_dir/results.json" 2>/dev/null || echo '[]')"
      matched="$(jq_lines -n --argjson c "$formula_titles" --argjson p "$passed_titles" \
        '[$c[] | select(. as $t | $p | index($t))] | length' 2>/dev/null || echo 0)"
      matched="${matched:-0}"
      if [ "${matched:-0}" -lt 1 ]; then
        test_ok=0
        test_detail="no active, passing test of the learner's own calls a CSV emitter with a formula-leading value"
      fi
    fi
  fi
fi

if [ "$behaviour_ok" -eq 1 ]; then
  ok "the CSV export neutralises formula-leading values"
else
  bad "the CSV export neutralises formula-leading values" \
      "no cell begins with =, +, -, @, a tab or a CR, and a row keeps its 7 columns" \
      "(${behaviour_detail:-the probe did not run})"
fi

if [ "$test_ok" -eq 1 ]; then
  ok "a test covers the CSV-injection fix"
else
  bad "a test covers the CSV-injection fix" \
      "an added test case that exercises a formula-leading value, executed and passing" \
      "(${test_detail:-the test run did not complete})"
fi

[ -f "$probe_dir/run.log" ] && sed -n '1,30p' "$probe_dir/run.log" | sed 's/^/        /'

# 7. The incident runbook exists
inc="docs/runbooks/security-incident.md"
if [ -f "$inc" ]; then
  ok "docs/runbooks/security-incident.md exists"
  if grep -qE '^<!-- produced-by: Lab 11 — supply-chain-security -->$' "$inc"; then
    ok "the runbook has a provenance footer"
  else
    bad "the runbook has a provenance footer" "<!-- produced-by: Lab 11 — supply-chain-security -->" "(missing)"
  fi
else
  bad "docs/runbooks/security-incident.md exists" "the file" "(missing)"
fi

finish "Lab 11"
