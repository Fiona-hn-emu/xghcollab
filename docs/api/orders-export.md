# Order export

> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

The order book, exported for reconciliation.

## `GET /orders/export.csv`

> **Planned.** There is no HTTP server in this repository. The transport is a
> plan, not a shipped surface — this document records the shape of the export
> so the service can expose it later.

### Query parameters

| Parameter    | Type   | Required | Meaning                                                         |
| ------------ | ------ | -------- | --------------------------------------------------------------- |
| `placedFrom` | string | no       | ISO timestamp. Only orders placed at or after it are exported.  |
| `placedTo`   | string | no       | ISO timestamp. Only orders placed at or before it are exported. |

Both bounds are **inclusive**. A bound that is omitted does not filter on that
side, so `placedFrom` alone exports everything from that moment onwards, and
`placedTo` alone exports everything up to it.

### Response

`text/csv`, UTF-8, with a header row and one row per order line.

```
order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents
```

### The function behind it

The export is produced by `exportOrderCsv` in
`src/application/exportReport.ts`:

```ts
export function exportOrderCsv(
  orders: Order[],
  filter?: { placedFrom?: any; placedTo?: string },
): string;
```

`orders` is the set of orders to export. `filter` is optional; with no
filter, the export contains every order, in the order given.

`placedFrom` accepts either an ISO timestamp string or a `Date`. A `Date` is
normalised to its ISO form before the comparison, so both spellings select
the same set of orders.

### Example

Two orders, one before the window and one inside it:

```ts
exportOrderCsv(
  [
    { id: 'o-1', placedAt: '2026-01-01T00:00:00.000Z', ... },
    { id: 'o-2', placedAt: '2026-01-02T00:00:00.000Z', ... },
  ],
  { placedFrom: '2026-01-02T00:00:00.000Z' },
);
```

exports `o-2` and not `o-1`, because the lower bound is inclusive and `o-1`
was placed before it.

<!-- produced-by: Lab 01 — issue-to-pr -->
