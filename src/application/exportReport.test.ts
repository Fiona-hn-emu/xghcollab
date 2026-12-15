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

const orderAt = (id: string, placedAt: string): Order => ({
  id,
  customerId: `c-${id}`,
  region: 'US-CA',
  placedAt,
  lines: [{ sku: 'SKU-1', quantity: 1, unitPriceCents: 100 }],
});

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
    expect(csv.split('\n')).toHaveLength(2);
    expect(csv.split('\n')[0]).toBe(
      'order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents',
    );
    expect(csv.split('\n')[1]).toBe('o-1,c-1,US-CA,2026-01-02T03:04:05.000Z,SKU-1,2,1500');
  });

  it('behaves exactly like toCsv when no filter is given', () => {
    const orders = [order('c-1'), order('c-2')];
    expect(exportOrderCsv(orders)).toBe(toCsv(orders));
  });

  it('keeps only the orders placed at or after placedFrom', () => {
    const orders = [
      orderAt('o-1', '2026-01-01T00:00:00.000Z'),
      orderAt('o-2', '2026-01-02T00:00:00.000Z'),
      orderAt('o-3', '2026-01-03T00:00:00.000Z'),
    ];
    const csv = exportOrderCsv(orders, { placedFrom: '2026-01-02T00:00:00.000Z' });
    expect(csv).toContain('o-2');
    expect(csv).toContain('o-3');
    expect(csv).not.toContain('o-1');
  });

  it('keeps only the orders placed at or before placedTo', () => {
    const orders = [
      orderAt('o-1', '2026-01-01T00:00:00.000Z'),
      orderAt('o-2', '2026-01-02T00:00:00.000Z'),
      orderAt('o-3', '2026-01-03T00:00:00.000Z'),
    ];
    const csv = exportOrderCsv(orders, { placedTo: '2026-01-02T00:00:00.000Z' });
    expect(csv).toContain('o-1');
    expect(csv).toContain('o-2');
    expect(csv).not.toContain('o-3');
  });

  it('includes both bounds of the range', () => {
    const orders = [
      orderAt('o-1', '2026-01-01T00:00:00.000Z'),
      orderAt('o-2', '2026-01-02T00:00:00.000Z'),
      orderAt('o-3', '2026-01-03T00:00:00.000Z'),
    ];
    const csv = exportOrderCsv(orders, {
      placedFrom: '2026-01-02T00:00:00.000Z',
      placedTo: '2026-01-02T00:00:00.000Z',
    });
    expect(csv).toContain('o-2');
    expect(csv).not.toContain('o-1');
    expect(csv).not.toContain('o-3');
  });

  it('accepts a Date as placedFrom', () => {
    const orders = [
      orderAt('o-1', '2026-01-01T00:00:00.000Z'),
      orderAt('o-2', '2026-01-02T00:00:00.000Z'),
    ];
    const csv = exportOrderCsv(orders, { placedFrom: new Date('2026-01-02T00:00:00.000Z') });
    expect(csv).toContain('o-2');
    expect(csv).not.toContain('o-1');
  });

  it('emits only the header when every order is filtered out', () => {
    const orders = [orderAt('o-1', '2026-01-01T00:00:00.000Z')];
    const csv = exportOrderCsv(orders, { placedFrom: '2026-02-01T00:00:00.000Z' });
    expect(csv).toBe('order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents');
  });
});
