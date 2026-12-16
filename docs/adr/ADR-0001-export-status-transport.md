# ADR-0001 — Export status transport

- **Status:** Accepted
- **Date:** 2026-12-16
- **Lab:** Lab 02

## Context

The export screen shows a spinner while an export runs, and there is no way
to ask what happened to it afterwards. Support issue #14 reports a spinner
that never stops, with no log line to say whether the request was even
received — and the report carries no reproduction steps, so there is no way
to ask "what happened to my export?" and get an answer.

Issue #12 makes the same point from the other end: a report that the export
returns an empty CSV for orders placed today. The export may have run and
produced nothing, or it may never have run. From the outside the two look
the same.

So the service needs a way to report the status of a long-running export.
Two shapes are available today. The client can poll an endpoint for the
status of an export it has started, or the server can push the status to the
client over a long-lived connection using Server-Sent Events.

Two constraints shape the choice. First, there is **no HTTP server in this
repository yet** — the export is a function call, and the transport is a
plan. Second, the people who will operate this are support engineers, and
the failure mode that generated issue #14 is silence: nothing arrives, so
nothing can be diagnosed. A design that can also be polled is worth more
than one that can only push, because polling leaves a request that a human
or a script can repeat.

The discussion in the `RFC` category — "Polling vs SSE for export status?"
(discussion #17) — put the two side by side. The objection to polling was
that it is wasteful: a client that polls every second generates a request
per second per open export, for a status that rarely changes. The objection
to SSE was that it is machinery: a long-lived connection, a hub that fans
out to connected clients, reconnection with `Last-Event-ID`, and a fallback
for proxies that buffer responses — against an export that finishes in under
a second most of the time.

## Decision

Use **polling** for export status, and make the status endpoint return the
whole state of the export rather than a bare boolean. An export is
identified by an id, the status endpoint answers for that id, and the client
polls it until it reports a terminal state.

Polling wins here for a reason that is not about efficiency: **a poll can be
replayed.** Support can ask for the status of an export hours later, from a
different machine, and get an answer. A push cannot be replayed — if the
connection was down when the export finished, the event is gone, and the
client is left in exactly the state issue #14 describes: a spinner that
never stops, and no log line.

The server will keep the status of the most recent exports for long enough
that a slow report can still be answered, and the status endpoint will
record who asked and when, so that a support question about an export can be
answered from the audit trail rather than from memory.

SSE is not rejected. If exports grow long enough that polling becomes the
dominant cost — long-running batch exports rather than ad-hoc ones — the
status endpoint already carries everything a push would need, and SSE can be
added on top of it without changing what a client asks for.

The work that follows from this decision is issue #18.

## Consequences

- The status endpoint must be idempotent and safe to call repeatedly. It
  will be, because it answers a question about a stored fact rather than
  starting anything.
- A client that polls too fast still generates load. The endpoint will report
  a suggested interval and the client is expected to honour it — but a
  misbehaving client cannot be prevented from asking, only from asking too
  often. That is a real cost of the choice, and this decision accepts it.
- **The export's own log line matters.** With polling, the status endpoint
  is the record of what happened. If it returns nothing, the diagnosis is
  "ask the endpoint", which is a better answer than "look at the logs" — and
  it means the endpoint has to be as durable as the export itself.
- The export id becomes part of the interface, so it has to be stable and
  unguessable. It also becomes something support will ask about, which makes
  it worth showing in the UI rather than hiding it.
- Nothing about the export's _behaviour_ changes. This decision is about how
  a client learns that the export finished, not about what the export does.
- Issue #14 is **not** fixed by this decision. It is recorded as
  `needs-repro`, because a report that cannot be reproduced is a report about
  the reporting as much as about the export. This ADR says what the answer
  will look like once it can be reproduced.

## Alternatives considered

- **Server-Sent Events.** Rejected for now, for the replay reason above: a
  push that is missed cannot be recovered, and "I missed it" is exactly the
  failure this is meant to fix. It also needs a hub, reconnection handling
  and a story for proxies that buffer responses, against a service that has
  no transport yet.
- **A WebSocket.** Rejected for the same reasons as SSE, plus the cost of
  maintaining a bidirectional protocol where the only message the client ever
  sends is "give me the status again".
- **A single status field on the order record, with the client reading the
  order.** Rejected: the status of an export is not a property of an order —
  one export can span many orders, and one order can appear in several
  exports. Putting it on the order would make the question "what happened to
  my export?" unanswerable in the general case.
- **Do nothing, and keep the export synchronous.** Rejected: it does not
  answer the question at all. The question was asked by a customer.
- **Return a status only while the export is running, and nothing
  afterwards.** Rejected: this is the same "you had to be there" problem as
  SSE, in a smaller package. An export that finished while the client was
  disconnected has to still be answerable.

<!-- produced-by: Lab 02 — triage-and-discuss -->
