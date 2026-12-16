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

// The order ids in a report, in the order they were emitted. The first column
// is the order id, and the first row is the header.
const idsIn = (csv: string): string[] =>
  csv
    .split('\n')
    .slice(1)
    .map((row) => row.split(',')[0])
    .filter((id): id is string => id !== undefined);

const HEADER = 'order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents';

describe('toCsv', () => {
  it('emits a header and one row per order line', () => {
    const csv = toCsv([order('c-1')]);
    expect(csv.split('\n')).toHaveLength(2);
    expect(csv.split('\n')[0]).toBe(
      'order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents',
    );
    expect(csv).toContain('o-1,c-1,US-CA');
  });

  it('emits an empty report for no orders', () => {
    expect(toCsv([])).toBe('order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents');
  });
});

describe('exportOrderCsv', () => {
  it('emits the same row shape as toCsv', () => {
    const csv = exportOrderCsv([order('c-1')]);
    expect(csv.split('\n')[0]).toBe(HEADER);
    expect(csv.split('\n')).toHaveLength(2);
    expect(csv).toContain('o-1,c-1,US-CA');
  });

  it('emits one row per order line', () => {
    const twoLines: Order = {
      ...order('c-1'),
      lines: [
        { sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 },
        { sku: 'SKU-2', quantity: 1, unitPriceCents: 900 },
      ],
    };
    const csv = exportOrderCsv([twoLines]);
    expect(csv.split('\n')).toHaveLength(3);
    expect(csv).toContain('o-1,c-1,US-CA');
    expect(csv).toContain('SKU-2');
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

  it('keeps only the orders placed at or after placedFrom', () => {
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

  it('keeps only the orders placed at or before placedTo', () => {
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

  it('applies both bounds at once', () => {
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
