# Flaky test triage

What to do when a CI check fails intermittently. A flaky test is a bug in the
test (or in the code it exercises), not a nuisance to re-run until it passes.

## Symptoms

- A check is green on one run and red on another with no code change between
  them.
- With a matrix the two legs disagree: `verify (24)` fails while `verify (25)`
  passes, or vice versa.
- The failure disappears when the job is re-run, which makes it tempting to
  ignore. Do not ignore it: the test is telling you it depends on something it
  does not control.

## How to diagnose

1. **Read the failing test and its output.** Note the expected and actual
   values and whether they differ between runs.
2. **Reproduce it locally in a loop.** Run the single test file repeatedly
   until it fails, for example:

   ```bash
   for i in $(seq 1 20); do pnpm test -- src/domain/discount.test.ts || break; done
   ```

3. **Look for uncontrolled inputs** in the test: `Math.random()`, the current
   time (`Date.now()`, `new Date()`), timeouts and races, network access,
   shared mutable state between tests, or iteration order that is not
   guaranteed.
4. **Decide whether the flakiness is in the test or in production code.** If
   the production code really is nondeterministic, fix it (or inject the
   clock/randomness); do not paper over it in the test.

## Incident: the sampled bulk-discount test

- **Test:** `src/domain/discount.test.ts` — "applies the bulk discount to a
  sampled order from the shipment".
- **Symptom:** it failed roughly half the time and made `verify (24)` and
  `verify (25)` disagree.
- **Root cause:** the test picked an order with `Math.random() < 0.5` from a
  shipment holding a 200_000-cent order and a 50_000-cent order, then expected
  the `BULK15` discount of 30_000 on whichever it picked. `BULK15` has a
  100_000-cent minimum, so the small order correctly gets 0, not 30_000.
  The test asserted the same expectation for two different inputs; whether it
  passed depended on the coin flip.
- **Fix:** remove the randomness. Assert both orders explicitly and
  deterministically:

  ```ts
  const shipment = [{ subtotalCents: 200_000 }, { subtotalCents: 50_000 }];
  expect(shipment.map((order) => discountCents(order.subtotalCents, 'BULK15'))).toEqual([
    30_000, 0,
  ]);
  ```

- **Verification:** run the discount test file in a loop (20+ runs) and confirm
  it passes every time; CI's two matrix legs both pass.

## Prevention

- No `Math.random()`, wall-clock time or network in unit tests. Inject a
  seed/clock when a test needs one.
- Make every assertion specific to one deterministic input. If a test samples
  data, test every sample or use a fixed seed.
- Treat every flaky failure as a bug report: triage it, fix it in the same
  pull request, and record the diagnosis (this runbook is the record).
- Do not routinely re-run a red job until it turns green; if a re-run was
  needed, that is a flake and deserves an entry here.

<!-- produced-by: Lab 06 — ci-gate -->
