import { describe, expect, it } from 'vitest';
import { taxCents, taxRateBps } from './tax.js';

describe('tax', () => {
  it('exposes the rate in basis points', () => {
    expect(taxRateBps('US-CA')).toBe(725);
    expect(taxRateBps('GB')).toBe(2000);
  });

  it('rejects an unknown region', () => {
    expect(() => taxRateBps('MARS')).toThrow('unknown region: MARS');
  });

  it('computes tax in cents, rounded to the nearest cent', () => {
    expect(taxCents(10_000, 'US-CA')).toBe(725);
    expect(taxCents(999, 'US-CA')).toBe(72);
  });

  it('rounds a refund half away from zero, not towards it', () => {
    // -1000 * 725 / 10_000 is exactly -72.5 cents of tax. Math.round would
    // give -72 and hand the customer a cent.
    expect(taxCents(-1_000, 'US-CA')).toBe(-73);
  });

  it('rounds a half cent up rather than dropping it', () => {
    // 1000 * 725 / 10_000 is exactly 72.5 cents of tax.
    expect(taxCents(1_000, 'US-CA')).toBe(73);
  });
});
