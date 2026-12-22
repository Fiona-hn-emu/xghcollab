# ADR 0001 — Export status transport: polling

- **Status:** Accepted
- **Date:** 2026-12-22
- **Lab:** Lab 02

## Context

Exporting an order report can take long enough that the client needs to know
when a job has finished. The status we need to report is small — running, done
or failed — and the API currently has no HTTP server; `GET /orders/export.csv`
is still planned. RFC Discussion #9 ("Polling vs SSE for export status?")
compared polling a status endpoint with pushing updates over Server-Sent
Events.

## Decision

We use polling. The client asks a status endpoint for an export job (for
example `GET /exports/{id}`) every few seconds until the job reaches a
terminal state: `done` or `failed`.

## Consequences

- A single status endpoint is simple to build, operate and retry, and works
  through proxies without long-lived connections.
- Clients see completion at most one poll interval late, and repeated polling
  adds request load.
- The status contract (`running` / `done` / `failed`) does not depend on the
  transport, so SSE can be added later without breaking clients.
- We now have to remember to keep the status endpoint available and
  idempotent, because clients will retry it.

## Alternatives considered

- **Server-Sent Events**: pushes updates immediately, but needs a long-lived
  connection per client and extra infrastructure for a latency requirement
  exports do not have.
- **Webhooks**: would require every client to expose a callback endpoint,
  which is unreasonable for a public API.
- **Synchronous export**: simplest to call, but large exports would hold the
  request open and hit timeouts.

<!-- produced-by: Lab 02 — triage-and-discuss -->
