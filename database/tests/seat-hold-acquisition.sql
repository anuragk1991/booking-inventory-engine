-- Verify atomic hold acquisition semantics against a disposable migrated database.
-- The UPDATE predicate is the concurrency boundary: only an available or expired
-- row can transition to held, and a successful transition increments its version.

BEGIN;

INSERT INTO venues (id, name, created_at, updated_at)
VALUES ('11000000-0000-4000-8000-000000000001', 'Hold Test Venue', NOW(), NOW());

INSERT INTO events (id, venue_id, name, starts_at, status, created_at, updated_at)
VALUES ('22000000-0000-4000-8000-000000000001',
        '11000000-0000-4000-8000-000000000001',
        'Hold Test Event', NOW() + INTERVAL '1 day', 'published', NOW(), NOW());

INSERT INTO seats (id, venue_id, section, row_label, seat_label, created_at, updated_at)
VALUES ('33000000-0000-4000-8000-000000000001',
        '11000000-0000-4000-8000-000000000001',
        'Test', 'A', '1', NOW(), NOW());

INSERT INTO event_seat_inventory
  (id, venue_id, event_id, seat_id, state, version, created_at, updated_at)
VALUES ('44000000-0000-4000-8000-000000000001',
        '11000000-0000-4000-8000-000000000001',
        '22000000-0000-4000-8000-000000000001',
        '33000000-0000-4000-8000-000000000001',
        'available', 0, NOW(), NOW());

DO $$
DECLARE
  changed integer;
  current_version bigint;
BEGIN
  UPDATE event_seat_inventory
  SET state = 'held',
      hold_id = '55000000-0000-4000-8000-000000000001',
      hold_expires_at = clock_timestamp() + INTERVAL '5 minutes',
      version = version + 1,
      updated_at = clock_timestamp()
  WHERE event_id = '22000000-0000-4000-8000-000000000001'
    AND seat_id = '33000000-0000-4000-8000-000000000001'
    AND (state = 'available' OR (state = 'held' AND hold_expires_at <= clock_timestamp()));
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 1 THEN RAISE EXCEPTION 'first hold should acquire exactly one seat'; END IF;

  UPDATE event_seat_inventory
  SET state = 'held',
      hold_id = '55000000-0000-4000-8000-000000000002',
      hold_expires_at = clock_timestamp() + INTERVAL '5 minutes',
      version = version + 1,
      updated_at = clock_timestamp()
  WHERE event_id = '22000000-0000-4000-8000-000000000001'
    AND seat_id = '33000000-0000-4000-8000-000000000001'
    AND (state = 'available' OR (state = 'held' AND hold_expires_at <= clock_timestamp()));
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 0 THEN RAISE EXCEPTION 'second active hold must not acquire the same seat'; END IF;

  UPDATE event_seat_inventory
  SET hold_expires_at = clock_timestamp() - INTERVAL '1 second'
  WHERE event_id = '22000000-0000-4000-8000-000000000001'
    AND seat_id = '33000000-0000-4000-8000-000000000001';

  UPDATE event_seat_inventory
  SET hold_id = '55000000-0000-4000-8000-000000000003',
      hold_expires_at = clock_timestamp() + INTERVAL '5 minutes',
      version = version + 1,
      updated_at = clock_timestamp()
  WHERE event_id = '22000000-0000-4000-8000-000000000001'
    AND seat_id = '33000000-0000-4000-8000-000000000001'
    AND state = 'held'
    AND hold_expires_at <= clock_timestamp();
  GET DIAGNOSTICS changed = ROW_COUNT;
  IF changed <> 1 THEN RAISE EXCEPTION 'expired hold should be reclaimable'; END IF;

  SELECT version INTO current_version
  FROM event_seat_inventory
  WHERE event_id = '22000000-0000-4000-8000-000000000001'
    AND seat_id = '33000000-0000-4000-8000-000000000001';
  IF current_version <> 2 THEN RAISE EXCEPTION 'successful acquisitions should increment version twice'; END IF;
END
$$;

ROLLBACK;
