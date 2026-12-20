# Flaky test triage

What to do when a CI check fails sometimes and passes other times, and how to
tell a flaky test from a real failure before you start changing code.

## The symptom

A check fails on one commit and passes on the next, with no change in between
that could explain it. On this repository it looked like this:

```
verify (24)  ❌  Failure - Main pnpm test
verify (25)  ❌  Failure - Main pnpm test

AssertionError: expected +0 to be 30000 // Object.is equality
  ❯ src/domain/discount.test.ts:27:61
```

Read that message on its own and it points straight at the product: _the bulk
discount was not applied_. `discountCents` is the function under suspicion,
and it is the function that was right.

## How to tell a flake from a real failure

Three checks, in this order. They cost minutes, and they save hours.

1. **Can the diff explain the failure?** If the change that produced the
   failure cannot possibly cause it, the failure is not about the change. Look
   at what the failing assertion actually depends on.
2. **Does the same commit give the same answer twice?** Re-run it. A real
   failure reproduces; a flake does not. This is the check most people skip,
   and it is the one that settles the question.
3. **Does the assertion mention the value it depended on?** If the assertion
   is a fixed literal while the input it is applied to is a variable, then the
   test is asserting one case while pretending to assert another.

Check 2, run locally against the same commit twelve times:

```
12 runs of the same commit: 4 passed, 8 failed
```

The commit had not changed. A discount calculation that produced a different
answer from the same input eight times out of twelve was never going to be a
calculation bug.

## What actually happened

The test picked one order out of a shipment at random and asserted a value
that only one of the two orders could produce:

```ts
const shipment = [{ subtotalCents: 200_000 }, { subtotalCents: 50_000 }];

const sampled = shipment[Math.floor(Math.random() * shipment.length)];
expect(discountCents(sampled.subtotalCents, 'BULK15')).toBe(30_000);
```

`BULK15` has a minimum subtotal of `100_000`. An order of `50_000` is below
it, so `discountCents(50_000, 'BULK15')` is `0` — correctly. But the
assertion demanded `30_000` regardless of which order was sampled, so half
the time it asked for a discount that the sampled order did not qualify for.

The defect was in the test's assumption, not in the discount code. A sample
is not a proof, and the property was written as though it held for the whole
set.

## The fix

Assert the rule over every member of the shipment instead of sampling one:

```ts
expect(discountCents(shipment[0]!.subtotalCents, 'BULK15')).toBe(30_000);
expect(discountCents(shipment[1]!.subtotalCents, 'BULK15')).toBe(0);
```

The test is now deterministic, and it is also **stronger** than the version
that flaked: it covers the qualifying order and the one below the minimum in
the same assertion, where the sampled version covered one of them at random.

### Why not the other repairs

| repair                   | why it is wrong                                                                                                     |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------- |
| Re-run until it is green | Hides the defect. The next person to touch that code inherits a test that fails for reasons nobody wrote down.      |
| Seed the RNG             | Makes the failure reproducible and leaves the assertion wrong. The test still checks one arbitrary member of a set. |
| Delete the test          | The rule still needed asserting, and the coverage threshold in `vitest.config.ts` still counts it.                  |
| Fix `discountCents`      | It was never wrong. Changing working code to satisfy a bad test is how a real bug gets introduced.                  |

## A red step hides the steps after it

The flake was introduced at commit `7fc80c9`, and that commit's CI failed at
`pnpm typecheck` — not at the test:

```
src/domain/discount.test.ts(27,26): error TS18048: 'sampled' is possibly 'undefined'.
```

The test never ran. The flake only became visible one commit later, at
`1ad94a1`, when the type annotation was added and the typecheck went green.

Two lessons. A red step stops the steps below it, so **the first red step is
not necessarily the first real problem** — and a fix that clears one red step
often uncovers the next. And a type error and a flaky test can hide behind
each other for a whole commit.

## Prevention

- **A test may not depend on a value it picked at random.** Assert over the
  whole set, or take the value as a parameter.
- **Keep the assertion and the input it depends on in the same expression.**
  A fixed literal against a variable input is a test that reads as if it
  asserts a general rule and does not.
- **Name the test after what it asserts, not after how it picks its input.**
  The test here is still called "applies the bulk discount to a sampled order
  from the shipment" although it no longer samples. A name that survives a
  change to the test's mechanics is a name that will mislead the next reader.
- **When a CI failure is not explicable by the diff, read the test before the
  code.** The failure message is written in terms of the code; it is not
  evidence about the code.

## Known gaps

- **The `!` in the fixed test is a symptom of `noUncheckedIndexedAccess`.**
  `shipment[0]` is typed as possibly undefined, so the assertion has to
  assert it away. Typing the shipment as a tuple (`as const`) removes the
  need for `!` and the type error that hid the flake in the first place.
- **Nothing here checks this document.** The lab's verifier confirms that
  this file exists and carries a provenance footer. It cannot tell whether the
  triage it describes was any good, which means it is worth being careful
  about anyway.
- **A flaky test is not the only kind of flake.** This one was a test with a
  wrong assumption. A test that depends on wall-clock time, on the order
  tests run in, or on a shared resource behaves the same way and is diagnosed
  the same way: find what the result depends on, and remove the dependency.

## Command reference

```bash
# the failing step and its assertion
gh run view <run-id> --repo <owner>/<repo> --log-failed

# every check run for a commit, with its conclusion
gh api repos/<owner>/<repo>/commits/<sha>/check-runs \
  --jq '.check_runs[] | "\(.name) \(.conclusion)"'

# the same commit, over and over
pnpm vitest run src/domain/discount.test.ts

# every run of one commit, including re-runs
gh api "repos/<owner>/<repo>/actions/runs?head_sha=<sha>&per_page=30" \
  --jq '.workflow_runs[] | "\(.id) \(.name) \(.conclusion)"'
```

<!-- produced-by: Lab 06 — ci-gate -->
