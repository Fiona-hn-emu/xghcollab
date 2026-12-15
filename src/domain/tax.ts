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
  const exact = (subtotalCents * taxRateBps(region)) / 10_000;
  // Round half away from zero. Math.round rounds half towards positive
  // infinity, so a refund of exactly half a cent was rounded to the wrong
  // side: Math.round(-72.5) is -72, and the customer kept the cent.
  return exact < 0 ? -Math.round(-exact) : Math.round(exact);
}
