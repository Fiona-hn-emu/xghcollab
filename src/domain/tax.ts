const TAX_RATES_BPS: Record<string, number> = {
  'US-CA': 725,
  'US-NY': 400,
  'US-TX': 625,
  GB: 2_000,
  DE: 1_900,
};

export function taxRateBps(region: string): number {
  const rate = TAX_RATES_BPS[region];
  if (rate === undefined) {
    throw new Error(`unknown region: ${region}`);
  }
  return rate;
}

export function taxCents(subtotalCents: number, region: string): number {
  // Round half up in integer arithmetic so a half-cent boundary is exact.
  return Math.floor((subtotalCents * taxRateBps(region) + 5_000) / 10_000);
}
