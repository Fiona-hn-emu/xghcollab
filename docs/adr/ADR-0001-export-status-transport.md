# ADR-0001 — Export status transport

- **Status:** Accepted
- **Date:** 2026-12-17
- **Lab:** Lab 02

## Context

`GET /orders/export.csv` is a single synchronous request: the server filters the
order list and returns the whole file as `text/csv` in one response. The file
grows with the order list, and for a large export both producing it and
transferring it can take minutes.

Two things follow from that, and neither of them is visible to the user. The
request occupies a server worker for its whole duration, so a client that
times out leaves that work running with nobody waiting for it. And until the
response arrives, the client can show nothing — it cannot tell a slow export
from a hung one, cannot report progress, and cannot cancel.

We want a companion API that reports the progress of a long export. The
mechanism and the information-flow model are open: the client can poll for
status, or the server can push status to the client. The choice falls on both
sides — the frontend has to implement the client half, the backend the server
half — and the two halves have to agree on a contract, so it is worth deciding
deliberately rather than reaching for the first option that works.

This ADR covers the transport of status. The export job model that produces an
export identifier is out of scope here and follows in a later decision.

## Decision

The export-status API is a poll endpoint.

The client starts an export, then reads its progress by requesting
`GET /orders/exports/{exportId}/status` on an interval — every few seconds —
while the export is in flight, and stops when the status reports a terminal
state.

The response carries the job state, a progress percentage and the moment the
status was last written:

```json
{
  "state": "running",
  "percent": 42,
  "updatedAt": "2026-12-17T09:41:00Z"
}
```

`state` is one of `queued`, `running`, `ready` or `failed`. `ready` and
`failed` are terminal; the client stops polling on either.

SSE is deferred, not rejected. It will be revisited in a later ADR, once the
export runs as a background job across more than one instance and there is
more than one consumer of the status channel.

## Consequences

What this makes easy: every HTTP client can poll, with no connection lifecycle
to operate, no long-lived response to time out and no fan-out to build. It
works unchanged through proxies, CDNs and corporate firewalls, because it is
an ordinary request. Scaling it costs one cheap read per polling client, which
is a far smaller commitment than a socket per client.

What this makes hard: progress is only as fresh as the poll interval, so a
client sees the export move in steps rather than continuously. Every client
needs its own interval and its own stop condition, and a client that polls
too eagerly is load the server did not need. There is no server-to-client
push, so nothing in the UI can react the instant the export changes state.

What you now have to remember: the poll interval, the set of states and the
shape of the status payload are part of the API contract, and changing any of
them is a breaking change. `failed` has to carry something a user can act on
— an error code, not only a flag — because a failed export that says only
"failed" has moved the problem rather than solved it. And the status payload is
the contract a later SSE channel has to carry, so it should not be shaped
around what polling happens to need.

## Alternatives considered

**Server-sent events.** One connection, updates pushed as they happen, and the
client does not poll. Not chosen because it is the more expensive half of the
trade: it needs connection lifecycle management — timeouts, reconnects, backoff
— proxy and load-balancer configuration that tolerates long-lived responses,
and a way to fan a job's progress out to whichever instance holds the
connection. That is the complexity the discussion flagged, paid before there is
a second consumer of the status channel. It stays open as a later ADR.

**Long-polling.** Holds a request open until there is something to report. It
keeps a server connection occupied per waiting client — the operational cost of
SSE — without the benefit of server-push, since the client still learns about
changes only as each request returns.

**WebSockets.** A bidirectional channel is more machinery than a one-way
progress signal needs.

**No status API.** The client keeps waiting on one request and cannot
distinguish a slow export from a hung one, cannot report progress, and cannot
cancel. This is where the discussion started.

<!-- produced-by: Lab 02 — triage-and-discuss -->
