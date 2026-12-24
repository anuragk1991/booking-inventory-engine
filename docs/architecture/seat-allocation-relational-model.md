# Seat Allocation Relational Model

## Decision

Use one durable allocation row for each event seat. The row is the serialization point for a scarce seat; hold and booking history are separate records. This avoids relying on a partial unique index over multiple lifecycle tables to express the core invariant.

The model is intentionally relational and PostgreSQL-first. It is a design contract to implement and test, not an assertion that migrations already exist.

## Core relations

- venues: venue identity and metadata.
- seats: stable seat identity within a venue; unique on (venue_id, seat_id).
- events: event instance at a venue, with sale window and lifecycle.
- event_seats: inventory rows materialised for seats offered at a specific event; unique on (event_id, seat_id), FK to the event and venue seat.
- seat_allocations: exactly one row per event_seat, unique/FK on event_seat_id. State is AVAILABLE, HELD or BOOKED. HELD requires current_hold_id and hold_expires_at; BOOKED requires current_booking_id. A CHECK constraint enforces state/column consistency.
- holds: immutable hold identity plus mutable lifecycle state, expiry, idempotency reference and version. Expiry is stored as timestamptz.
- bookings: durable booking identity and lifecycle. A confirmed booking references the hold and simulated payment operation.
- booking_items: the seats included in a booking, unique on (booking_id, event_seat_id).
- idempotency_records: scoped key, request fingerprint, processing/result state and response reference, protected by a unique constraint.

Use composite foreign keys where tenant ownership applies. If a booking can contain multiple seats, all selected allocation rows are locked in ascending event_seat_id order within one transaction.

## State transitions

| From | To | Required guard |
|---|---|---|
| AVAILABLE | HELD | allocation row locked; no unexpired hold; create hold and update allocation atomically |
| HELD | BOOKED | allocation still points to this hold; hold is ACTIVE and unexpired; simulated payment authorised per workflow |
| HELD | AVAILABLE | same current hold; expiry/release wins guarded transition |
| BOOKED | AVAILABLE | cancellation policy permits release; booking cancellation and allocation update commit together |

Every transition checks affected-row counts and increments a version. Hold confirmation and expiry race on the same allocation/hold state; only one guarded transition can commit. A stale worker cannot release a seat now owned by a newer hold because it must match current_hold_id and version.

## Transaction outline for a hold

1. Validate event sale window and request shape before opening the transaction.
2. Begin a PostgreSQL transaction.
3. Lock requested event_seats/seat_allocations in deterministic ascending ID order using SELECT FOR UPDATE.
4. Re-check event state and allocation state under the lock.
5. Create the hold and update all selected allocation rows to HELD with hold ID and expiry.
6. Persist the idempotency result and outbox event in the same transaction.
7. Commit; only then return the hold response.

Do not call a payment provider while holding inventory locks. The payment simulator is a separate idempotent workflow after the hold is committed.

## Expiry worker

Claim due hold IDs in bounded batches with FOR UPDATE SKIP LOCKED, but re-check each allocation current_hold_id, hold state and expiry in the transition transaction. A worker must never free an allocation merely because an old hold row is expired. A late worker encountering a confirmed booking or replacement hold is a no-op with an observable outcome.

## Integrity constraints to implement

- Unique (venue_id, seat_code) on seats.
- Unique (event_id, seat_id) on event_seats.
- Unique (event_seat_id) on seat_allocations, with FK to event_seats.
- CHECK constraints coupling allocation state with required ownership/expiry columns.
- Unique (booking_id, event_seat_id) on booking_items.
- Unique scoped idempotency key and stable simulated provider operation reference.
- Foreign keys prevent allocation/booking references from crossing event or tenant boundaries.

A unique allocation row prevents two concurrent transactions from creating competing ownership records. The row lock plus guarded state/version update prevents oversell and stale expiry/release. Application-level availability checks remain advisory only.

## Query and index expectations

Index event_seats by (event_id, seat_id), allocations by (state, hold_expires_at, event_seat_id) for expiry scans, holds by (state, expires_at, id), and booking_items by (booking_id, event_seat_id). Validate plans with realistic synthetic seat counts before adding covering indexes.

## Test matrix

Against real PostgreSQL and independent connections, test two simultaneous holds for one seat, multi-seat requests with reversed input order, confirmation vs expiry, stale expiry after a replacement hold, repeated release, duplicate idempotency keys and transaction rollback after partial multi-seat failure. Assert exactly one active allocation owner and no orphaned holds/bookings after every race.
