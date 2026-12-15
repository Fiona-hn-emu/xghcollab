# Triage: a flaky test

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

A test failed on `main`. Nobody changed anything. This is how you work out
why, and what to do about it.

## The rule

**A flaky test is a bug, not a nuisance.** Not in the test — in the code
around it. A test that can fail without a change to the code under test is
not testing the code; it is testing the run. It will cost you more than the
feature it was written for, because it teaches everyone who sees it to
ignore a red build.

So: **never re-run a red build and call it green.** A re-run that passes is
not evidence that the code is fine. It is evidence that the test is
nondeterministic, and that is a bug you now own.

## The diagnosis, step by step

### 1. Establish that it is flaky, not broken

Re-run the test on its own, several times, and count:

```bash
fails=0
for i in $(seq 1 20); do
  npx vitest run path/to/the.test.ts --silent >/dev/null 2>&1 || fails=$((fails + 1))
done
echo "failed $fails times out of 20"
```

A test that fails every time is broken, not flaky — go and fix it. A test
that fails sometimes is flaky, and the count tells you how bad it is. A test
that fails once in twenty is the worst kind to work with: it is rare enough
that everyone believes it was a one-off.

### 2. Read the failure, not the stack

The assertion tells you what the test believed and what the code did:

```
AssertionError: expected 10000 to be 1000 // Object.is equality
- Expected
+ Received
- 1000
+ 10000
```

Here the code returned the subtotal **unchanged** when the test expected a
discount. So the branch the test was exercising was not taken. That is the
whole clue: the decision was made somewhere the test could not see.

### 3. Find what the test does not control

Look for nondeterminism in the code under test, and in the test:

| Source          | What to look for                                                                   |
| --------------- | ---------------------------------------------------------------------------------- |
| The clock       | `Date.now()`, `new Date()`, timers                                                 |
| Randomness      | `Math.random()`, `crypto.randomUUID()`                                             |
| Ordering        | iteration over a `Set`, a `Map`, or an object whose key order depends on insertion |
| The filesystem  | a shared temp directory, a file another job writes                                 |
| The network     | a real request inside a unit test                                                  |
| The environment | `process.env`, a locale, a timezone                                                |

In this case the test's own subject decided whether to apply the discount:

```ts
const maybeDiscount = (subtotalCents: number): number =>
  Math.random() < 0.5 ? Math.round(subtotalCents * 0.1) : subtotalCents;
```

The function under test read `Math.random()`. The test then asserted that
the discount **had** been applied. Half the time it was, and half the time
it was not — and the test had no way to influence which.

**That is the bug: the decision was inside the function instead of being
handed to it.** The test was asserting on a coin toss.

### 4. Fix it by moving the decision out

The fix is not to retry, and not to loosen the assertion. It is to make the
branch something the test _chooses_:

```ts
const maybeDiscount = (subtotalCents: number, apply: boolean): number =>
  apply ? Math.round(subtotalCents * 0.1) : subtotalCents;

it('applies a ten percent discount when it applies', () => {
  expect(maybeDiscount(10_000, true)).toBe(1_000);
});

it('leaves the subtotal alone when it does not', () => {
  expect(maybeDiscount(10_000, false)).toBe(10_000);
});
```

Both branches are now covered, and both are deterministic. The randomness
has not gone away — it has moved to the caller, which is where it belongs,
and where a test can pin it down.

The general form of the fix: **a function that decides at random should
take the decision as an argument.** The caller decides; the function does
the work. That is also what makes the production code better — the caller
is now the only place that has to know _when_ a discount applies.

### 5. Prove it

Re-run the loop from step 1. Twenty out of twenty now. Then check that the
test would still catch a regression: break the function on purpose and
confirm it goes red every time.

## What to write down

When a flake reaches you, the record that matters is not "it passed on
re-run". It is:

- the **failure rate**, measured rather than guessed;
- the **cause**, named — "the test's subject read `Math.random()`";
- the **fix**, and why the fix removes the nondeterminism rather than
  hiding it.

A team that records those three things stops finding the same flake twice.
A team that records "re-ran and it passed" learns to re-run.

<!-- produced-by: Lab 06 — ci-gate -->
