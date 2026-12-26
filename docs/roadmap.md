# Roadmap

## M0 — Architecture and invariants
- [x] Repository bootstrap and Laravel/PHP/PostgreSQL decision
- [ ] Threat model and deployment/security review
- [x] Inventory integrity and concurrency contract

## M1 — Executable Laravel foundation
- [ ] Laravel 13 + PHP 8.5 scaffold and committed composer.lock
- [ ] Modular application boundaries
- [x] PostgreSQL Docker Compose service and health check
- [x] First PostgreSQL venue/event/seat inventory migration
- [ ] CI with Composer locked install, audit, PHPStan, Pint and Pest/PHPUnit
- [ ] Execute migration and rollback against PostgreSQL in CI
- [ ] Stable API error contract and request correlation
- [x] No Redis dependency in initial correctness path

## M2 — Venue, event and seat inventory
- [x] Base venue/event/seat and event-seat allocation schema
- [ ] Synthetic fixtures, availability query and documented query plan
- [ ] PostgreSQL integration tests

## M3 — Holds and oversell prevention
- Temporary holds with database expiry
- Atomic seat allocation and conflict response
- Independent-connection concurrency tests
- Race-safe confirmation/release/expiry transitions

## M4 — Booking and payment simulation
- Idempotent booking commands
- Deterministic simulated payment outcomes
- Confirmation, cancellation and simulated refund/reversal
- Outbox, retry-safe workers and reconciliation where justified

## M5 — Reliability and performance
- Deadlock/timeout handling and failure injection
- OpenTelemetry, metrics, dashboards and SLOs
- Reproducible throughput and p50/p95/p99 measurements
- Backup/restore and operational runbooks

No payment integration, benchmark, production deployment or recovery result is claimed until demonstrated.
