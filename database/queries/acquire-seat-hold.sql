-- Atomic, single-seat hold acquisition.
-- Parameters: $1 event UUID, $2 seat UUID, $3 new hold UUID, $4 expiry timestamptz.
-- A concurrent UPDATE rechecks this predicate after waiting for the row lock.
UPDATE event_seat_inventory
SET state = 'held',
    hold_id = $3,
    hold_expires_at = $4,
    booking_id = NULL,
    version = version + 1,
    updated_at = clock_timestamp()
WHERE event_id = $1
  AND seat_id = $2
  AND (
    state = 'available'
    OR (state = 'held' AND hold_expires_at <= clock_timestamp())
  )
RETURNING id, event_id, seat_id, hold_id, hold_expires_at, version;
