# PostgreSQL seat inventory schema

This slice creates venues, events, venue seats and one durable inventory row per event-seat pair. Hold history, bookings, payments and workers are intentionally deferred.

Integrity decisions:
- Unique (event_id, seat_id) gives each event-seat pair exactly one inventory row.
- Composite foreign keys (venue_id, event_id) and (venue_id, seat_id) prevent combining an event and seat from different venues.
- A CHECK constraint keeps state and ownership columns consistent.
- A partial expiry index contains held rows only and supports bounded expiry scans.
- version is the compare-and-set token for later guarded transitions; application code does not increment it yet.

Next transition contract: a hold operation must update an available row with a conditional state predicate, set hold ID/expiry and increment version in one transaction. Confirmation and expiry must compare current hold ID, state and expiry/version so a stale worker cannot release a replacement hold. Multi-seat operations lock rows in ascending inventory ID order.

The migration intentionally does not create booking rows or enforce a booking foreign key yet; those arrive with the booking lifecycle migration. Application code must not write state outside the inventory transition service.

Set a disposable local database password in the shell before starting PostgreSQL:

    export POSTGRES_PASSWORD="$(openssl rand -hex 24)"
    docker compose up -d postgres
    docker compose ps

Compose refuses to start if POSTGRES_PASSWORD is missing. Keep credentials in the local environment or an ignored .env file; never commit .env files. GitHub Actions supplies a throwaway validation-only value for configuration parsing.

PostgreSQL is exposed on localhost:5433 to avoid colliding with the event platform database. Do not reuse local credentials outside development.

This is a local single-instance database, not staging or production. The named volume is not a backup. No restore drill or RPO/RTO is claimed.

Validation limitation: the migration has been reviewed for composite foreign keys, state checks and partial-index semantics, but not executed because the Laravel scaffold and Docker runtime are not present in this repository yet. Execute migration and rollback against PostgreSQL in the next scaffold/CI milestone.
