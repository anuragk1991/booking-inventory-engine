# Roadmap

## M0 — Architecture and invariants

- [x] Repository bootstrap and Laravel/PHP/PostgreSQL decision
- [x] Inventory integrity and concurrency contract
- [ ] Threat model and deployment topology

## M1 — Executable Laravel foundation

- Laravel 13 + PHP 8.5 scaffold and committed composer.lock.
- Modular application structure with explicit domain/application/infrastructure boundaries.
- PostgreSQL Docker Compose service and health/readiness checks.
- CI with Composer locked install, audit, PHPStan, Pint and Pest/PHPUnit.
- Stable API error contract and request correlation.
- No Redis dependency in the initial correctness path.

## M2 — Venue, event and seat inventory

- Synthetic venue/event/seat-map fixtures.
- Tenant-aware relational schema and database constraints.
- Availability query with documented indexes and query plans.
- PostgreSQL integration tests.

## M3 — Holds and oversell prevention

- Temporary holds with database expiry.
- Atomic seat allocation and conflict response.
- Concurrency tests using independent PostgreSQL connections.
- Race-safe confirmation/release/expiry transitions.

## M4 — Booking and payment simulation

- Idempotent booking commands.
- Deterministic simulated payment authorisation/capture/failure.
- Confirmation, cancellation and simulated refund/reversal.
- Outbox, retry-safe workers and reconciliation where justified.

## M5 — Reliability and performance

- Deadlock/timeout handling and failure injection.
- OpenTelemetry, metrics, dashboards and SLOs.
- Reproducible throughput and p50/p95/p99 measurements with hardware and test conditions recorded.
- Backup/restore and operational runbooks.

No payment integration, benchmark, production deployment or recovery result is claimed until it is implemented and demonstrated.
