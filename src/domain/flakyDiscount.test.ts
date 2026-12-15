import { describe, expect, it } from 'vitest';

// The discount applies only sometimes - and the decision belongs to the
// CALLER, not to the function under test. The test drives it.
const maybeDiscount = (subtotalCents: number, apply: boolean): number =>
  apply ? Math.round(subtotalCents * 0.1) : subtotalCents;

describe('a discount', () => {
  it('applies a ten percent discount when it applies', () => {
    expect(maybeDiscount(10_000, true)).toBe(1_000);
  });

  it('leaves the subtotal alone when it does not', () => {
    expect(maybeDiscount(10_000, false)).toBe(10_000);
  });
});
