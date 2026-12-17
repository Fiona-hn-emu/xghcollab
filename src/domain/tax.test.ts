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

  it('rounds a fraction of a cent up instead of truncating it', () => {
    // 7 cents at 7.25% is 0.5075 cents of tax: 1 cent rounded, 0 truncated.
    expect(taxCents(7, 'US-CA')).toBe(1);
    // 3 500 cents at 7.25% is 253.75 cents of tax: 254 rounded, 253 truncated.
    expect(taxCents(3_500, 'US-CA')).toBe(254);
  });

  it('rounds a half cent up', () => {
    // 200 cents at 7.25% is exactly 14.5 cents of tax: 15 rounded, 14 truncated.
    expect(taxCents(200, 'US-CA')).toBe(15);
  });
});
