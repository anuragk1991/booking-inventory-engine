-- Integration assertions for PostgreSQL inventory constraints.
-- Run after the project migration against a disposable database.

BEGIN;

INSERT INTO venues (id, name, created_at, updated_at)
VALUES ('10000000-0000-4000-8000-000000000001', 'Constraint Test Venue', NOW(), NOW());

INSERT INTO events (id, venue_id, name, starts_at, status, created_at, updated_at)
VALUES (
  '20000000-0000-4000-8000-000000000001',
  '10000000-0000-4000-8000-000000000001',
  'Constraint Test Event',
  NOW() + INTERVAL '1 day',
  'published',
  NOW(),
  NOW()
);

INSERT INTO seats (id, venue_id, section, row_label, seat_label, created_at, updated_at)
VALUES (
  '30000000-0000-4000-8000-000000000001',
  '10000000-0000-4000-8000-000000000001',
  'Test',
  'A',
  '1',
  NOW(),
  NOW()
);

DO $$
BEGIN
  BEGIN
    INSERT INTO event_seat_inventory (
      id, venue_id, event_id, seat_id, state, version, created_at, updated_at
    ) VALUES (
      '40000000-0000-4000-8000-000000000001',
      '10000000-0000-4000-8000-000000000001',
      '20000000-0000-4000-8000-000000000001',
      '30000000-0000-4000-8000-000000000001',
      'available',
      -1,
      NOW(),
      NOW()
    );
    RAISE EXCEPTION 'Expected negative inventory version to be rejected';
  EXCEPTION WHEN check_violation THEN
    NULL;
  END;

  BEGIN
    INSERT INTO event_seat_inventory (
      id, venue_id, event_id, seat_id, state, version, created_at, updated_at
    ) VALUES (
      '40000000-0000-4000-8000-000000000002',
      '10000000-0000-4000-8000-000000000001',
      '20000000-0000-4000-8000-000000000001',
      '30000000-0000-4000-8000-000000000001',
      'unknown',
      0,
      NOW(),
      NOW()
    );
    RAISE EXCEPTION 'Expected unsupported inventory state to be rejected';
  EXCEPTION WHEN check_violation THEN
    NULL;
  END;
END
$$;

ROLLBACK;
