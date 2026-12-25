import type { Order } from '../domain/order.js';

const COLUMNS = 'order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents';

// A spreadsheet evaluates a cell that begins with =, +, - or @ as a formula.
// A leading tab or carriage return is a trigger too: the spreadsheet may skip
// the whitespace and then evaluate what follows.
const RISKY_PREFIX = /^[=+\-@\t\r]/;

function csvCell(value: string): string {
  const safe = RISKY_PREFIX.test(value) ? `'${value}` : value;
  return /[",\n]/.test(safe) ? `"${safe.replace(/"/g, '""')}"` : safe;
}

export function toCsv(orders: Order[]): string {
  const rows: string[] = [];
  for (const order of orders) {
    for (const line of order.lines) {
      rows.push(
        [
          order.id,
          order.customerId,
          order.region,
          order.placedAt,
          line.sku,
          String(line.quantity),
          String(line.unitPriceCents),
        ]
          .map(csvCell)
          .join(','),
      );
    }
  }
  return [COLUMNS, ...rows].join('\n');
}

export function exportOrderCsv(
  orders: Order[],
  filter?: { placedFrom?: string; placedTo?: string },
): string {
  if (!filter || (!filter.placedFrom && !filter.placedTo)) {
    return toCsv(orders);
  }
  const filtered = orders.filter(
    (order) =>
      (filter.placedFrom ? order.placedAt >= filter.placedFrom : true) &&
      (filter.placedTo ? order.placedAt <= filter.placedTo : true),
  );
  return toCsv(filtered);
}
