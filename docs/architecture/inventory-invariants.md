# Inventory Invariants and Concurrency Contract

## Core invariants

1. A seat for a given event can have at most one active hold or confirmed booking.
2. A hold can be confirmed only while active and before its expiry instant, unless the business contract explicitly defines a grace period.
3. A hold can be released or expired only once; repeated commands are idempotent.
4. A booking can be confirmed only after the simulated payment workflow reaches its permitted success state.
5. A cancellation/refund simulation cannot restore inventory twice.
6. Every tenant-owned record and relationship is tenant-consistent.
7. All state transitions are auditable and versioned.

## Database as authority

Represent scarce seat inventory with a unique key over event_id and seat_id and a state/owner model that can be transitioned atomically. Use tenant-aware composite constraints where tenant ownership applies. A partial unique index may enforce one active allocation per seat if the chosen schema represents holds and bookings as separate rows. The concrete schema must be reviewed against PostgreSQL's constraint semantics before implementation.

Use a transaction and SELECT ... FOR UPDATE for multi-row decisions where needed, or a single conditional UPDATE with a version/state predicate for a narrow transition. Check affected-row counts and return a conflict when another request wins. Do not rely on an application-level availability check followed by a later unguarded write.

## Hold expiry race

Confirmation and expiry both compete to transition the same hold from ACTIVE. Each operation locks or conditionally updates the hold using state and expiry predicates. Exactly one transition may succeed. Expiry workers claim bounded batches with SKIP LOCKED and re-check state/expiry at transition time. Queue delivery is at-least-once; repeated expiry jobs are safe.

## Idempotency

Use a unique idempotency scope and key, plus a request fingerprint. Persist in-progress/completed result state in the same transaction as the operation where possible. A retry with the same key and same fingerprint returns the prior result; a different fingerprint is rejected. Never use an unbounded in-memory cache as the idempotency authority.

## Deadlocks and timeouts

Define a stable lock acquisition order for all multi-seat and multi-row workflows. Keep transactions short and avoid network calls while locks are held. Retry only recognised transient database errors, with bounded attempts and jitter, and only when the operation is idempotent. Surface exhausted retries as a safe conflict/retryable failure and emit metrics.

## Testing requirements

Run concurrency tests against PostgreSQL using independent database connections/processes. Cover simultaneous hold attempts for one seat, confirmation vs expiry, duplicate idempotency keys, multi-seat booking conflicts, cancellation/refund replay and deadlock/timeout recovery. Assert database invariants after each race, not merely HTTP response codes.
