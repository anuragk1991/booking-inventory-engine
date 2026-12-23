# ADR 0001: Laravel and PostgreSQL for Transactional Booking

- Status: Accepted
- Date: 2026-12-23

## Context

The system demonstrates scarce-inventory booking where concurrent requests must never oversell seats. Correctness depends on database transactions, constraints, locking, idempotency and retry-safe workflows. The application framework should support clear use cases and productive testing without hiding database semantics.

## Decision

- Runtime: PHP 8.5 baseline.
- Framework: Laravel 13, Composer constraint ^13.0, subject to supported PHP compatibility.
- Database: PostgreSQL as the system of record.
- Local infrastructure: Docker Compose.
- Tests: Pest or PHPUnit for unit/feature tests, plus real PostgreSQL integration and concurrency tests. SQLite is not a substitute for PostgreSQL locking/constraint tests.
- Static analysis/style: PHPStan and Laravel Pint.
- CI: GitHub Actions with composer.lock, composer install, Composer audit, static analysis and tests.
- Observability: OpenTelemetry, Prometheus and Grafana added with operational vertical slices.
- Redis is deferred. It may be introduced for cache/coordination only when justified; it is not the source of truth for seat inventory, hold ownership or booking state.

## Data integrity

PostgreSQL constraints are the final integrity boundary. Inventory and reservation transitions occur in explicit transactions. Select row-level locks or conditional updates based on the invariant and query plan; document lock ordering and keep transactions short. Do not perform network/payment calls while holding inventory locks.

Temporary holds have a database expiry timestamp and explicit lifecycle. Expiry workers claim due holds safely, then transition them using guarded state/version predicates. Confirmation and expiry race through the same database invariants so only one transition wins.

Idempotency keys are scoped by tenant/client and operation. Store request fingerprint, processing state and result under a unique constraint. Reuse with a different request fingerprint is rejected. Payment simulation uses deterministic synthetic outcomes and idempotent provider references; no real payment APIs or credentials.

## Workflow and reliability

Booking, hold, payment simulation and confirmation are separate state transitions. For asynchronous cross-step workflows, use an outbox and explicit Saga/compensation only where a real multi-step boundary requires it. Reconciliation detects and repairs mismatches; it does not silently mutate history.

## Version and dependency policy

Commit composer.json and composer.lock. Use composer install in CI and deployment; run composer update only in reviewed dependency-update pull requests. Pin the runtime image to a supported PHP minor line, run Composer security audit, and upgrade Laravel/PHP through tested PRs. No dev-main or wildcard dependency constraints.

## Alternatives

- Symfony/Doctrine: capable, but Laravel is selected to align with the owner's preferred PHP ecosystem and provide a cohesive framework for this portfolio.
- Node.js/TypeScript: retained for the separate event platform; Laravel is a strong fit for this database-centric transactional domain.
- Redis as inventory authority: rejected because cache/lock state must not replace transactional database constraints.
- Distributed services from day one: rejected; keep the initial workflow in one deployable application until a measurable boundary justifies extraction.

## Revisit when

A measured database contention bottleneck, independent scaling requirement, regulatory boundary or supported-runtime lifecycle change warrants a new decision.
