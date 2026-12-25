import { describe, expect, it } from 'vitest';
import { exportOrderCsv, toCsv } from './exportReport.js';
import type { Order } from '../domain/order.js';

const order = (customerId: string): Order => ({
  id: 'o-1',
  customerId,
  region: 'US-CA',
  placedAt: '2026-01-02T03:04:05.000Z',
  lines: [{ sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 }],
});

const datedOrder = (id: string, placedAt: string): Order => ({
  ...order('c-1'),
  id,
  placedAt,
});

const HEADER = 'order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents';

// Read the emitted data row. With noUncheckedIndexedAccess the second line is
// string | undefined, so say what we mean instead of asserting it away.
const dataRow = (csv: string): string => {
  const row = csv.split('\n')[1];
  if (row === undefined) throw new Error('the export emitted no row');
  return row;
};

const FORMULA = "=cmd|'/c calc'!A1";

// The order ids in a report, in the order they were emitted. The first column
// is the order id and the first row is the header.
const idsIn = (csv: string): string[] =>
  csv
    .split('\n')
    .slice(1)
    .map((row) => row.split(',')[0])
    .filter((id): id is string => id !== undefined);

describe('toCsv', () => {
  it('emits a header and one row per order line', () => {
    const csv = toCsv([order('c-1')]);
    expect(csv.split('\n')).toHaveLength(2);
    expect(csv.split('\n')[0]).toBe(HEADER);
    expect(csv).toContain('o-1,c-1,US-CA');
  });

  it('emits an empty report for no orders', () => {
    expect(toCsv([])).toBe(HEADER);
  });
});

describe('exportOrderCsv', () => {
  it('emits the same header and row shape as toCsv', () => {
    const csv = exportOrderCsv([order('c-1')]);
    expect(csv.split('\n')[0]).toBe(HEADER);
    expect(csv.split('\n')).toHaveLength(2);
    expect(csv).toContain('o-1,c-1,US-CA');
  });

  it('emits one row per order line', () => {
    const twoLineOrder: Order = {
      ...order('c-1'),
      lines: [
        { sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 },
        { sku: 'SKU-2', quantity: 1, unitPriceCents: 900 },
      ],
    };
    expect(exportOrderCsv([twoLineOrder]).split('\n')).toHaveLength(3);
  });

  it('returns every order when no filter is given', () => {
    const csv = exportOrderCsv([
      datedOrder('o-1', '2026-01-01T00:00:00.000Z'),
      datedOrder('o-2', '2026-01-05T00:00:00.000Z'),
    ]);
    expect(idsIn(csv)).toEqual(['o-1', 'o-2']);
  });

  it('treats an empty filter as no filter', () => {
    const csv = exportOrderCsv(
      [
        datedOrder('o-1', '2026-01-01T00:00:00.000Z'),
        datedOrder('o-2', '2026-01-05T00:00:00.000Z'),
      ],
      {},
    );
    expect(idsIn(csv)).toEqual(['o-1', 'o-2']);
  });

  it('keeps only orders placed at or after placedFrom', () => {
    const csv = exportOrderCsv(
      [
        datedOrder('o-1', '2026-01-01T00:00:00.000Z'),
        datedOrder('o-2', '2026-01-03T00:00:00.000Z'),
        datedOrder('o-3', '2026-01-05T00:00:00.000Z'),
      ],
      { placedFrom: '2026-01-03T00:00:00.000Z' },
    );
    expect(idsIn(csv)).toEqual(['o-2', 'o-3']);
  });

  it('keeps only orders placed at or before placedTo', () => {
    const csv = exportOrderCsv(
      [
        datedOrder('o-1', '2026-01-01T00:00:00.000Z'),
        datedOrder('o-2', '2026-01-03T00:00:00.000Z'),
        datedOrder('o-3', '2026-01-05T00:00:00.000Z'),
      ],
      { placedTo: '2026-01-03T00:00:00.000Z' },
    );
    expect(idsIn(csv)).toEqual(['o-1', 'o-2']);
  });

  it('applies placedFrom and placedTo together', () => {
    const csv = exportOrderCsv(
      [
        datedOrder('o-1', '2026-01-01T00:00:00.000Z'),
        datedOrder('o-2', '2026-01-03T00:00:00.000Z'),
        datedOrder('o-3', '2026-01-05T00:00:00.000Z'),
      ],
      { placedFrom: '2026-01-02T00:00:00.000Z', placedTo: '2026-01-04T00:00:00.000Z' },
    );
    expect(idsIn(csv)).toEqual(['o-2']);
  });

  it('emits only the header when the filter matches nothing', () => {
    const csv = exportOrderCsv([datedOrder('o-1', '2026-01-01T00:00:00.000Z')], {
      placedFrom: '2027-01-01T00:00:00.000Z',
    });
    expect(csv).toBe(HEADER);
  });
});

describe('CSV injection', () => {
  it('neutralises a formula-leading customer id in toCsv', () => {
    const row = dataRow(toCsv([order(FORMULA)]));
    expect(row.split(',')[1]).toBe("'=cmd|'/c calc'!A1");
  });

  it('neutralises a formula-leading customer id in exportOrderCsv', () => {
    const row = dataRow(exportOrderCsv([order(FORMULA)]));
    expect(row.split(',')[1]).toBe("'=cmd|'/c calc'!A1");
  });

  it('neutralises every formula-leading prefix', () => {
    const payloads = ['=1+1', '+1+1', '-1+1', '@SUM(A1)', '\t=1+1', '\r=1+1'];
    for (const payload of payloads) {
      for (const emit of [toCsv, exportOrderCsv]) {
        const row = dataRow(emit([order(payload)]));
        expect(row.split(',')[1]).toBe(`'${payload}`);
      }
    }
  });

  it('quotes a customer id containing a comma', () => {
    const row = dataRow(toCsv([order('Acme, Inc.')]));
    expect(row).toContain('"Acme, Inc."');
  });

  it('escapes double quotes in a quoted cell', () => {
    const row = dataRow(toCsv([order('Acme "The Best", Inc.')]));
    expect(row).toContain('"Acme ""The Best"", Inc."');
  });
});
