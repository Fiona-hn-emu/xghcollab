# GET /orders/export.csv

Exports the order list as CSV.

## Query parameters

| Name         | Type   | Required | Description                                               |
| ------------ | ------ | -------- | --------------------------------------------------------- |
| `placedFrom` | string | no       | Include orders placed at or after this ISO-8601 instant.  |
| `placedTo`   | string | no       | Include orders placed at or before this ISO-8601 instant. |

Both bounds are inclusive. Omit both (or pass an empty filter object) to
export every order.

## Response

`text/csv`, with the header row:

> order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents

and one row per order line.

<!-- produced-by: Lab 01 — issue-to-pr -->
