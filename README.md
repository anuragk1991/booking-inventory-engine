# Booking & Inventory Engine

An independently developed portfolio project demonstrating transactional correctness, inventory integrity, concurrency control and reliable booking workflows.

## Technology baseline

- PHP 8.5 and Laravel 13
- PostgreSQL as the transactional system of record
- Redis deferred unless a measured use case justifies it; correctness-critical holds and inventory state remain database-backed
- Docker Compose for reproducible local development
- Pest/PHPUnit for unit, feature and PostgreSQL concurrency tests
- PHPStan and Laravel Pint for static analysis and code style
- GitHub Actions for CI, dependency and security checks
- OpenTelemetry, Prometheus and Grafana as observability is implemented

## Domain

A synthetic ticketing and seat-reservation system: venues, events, seat maps, inventory, temporary holds, bookings, simulated payment authorisation/capture, cancellation and simulated refunds/reversals. No real payments or customer data.

## Correctness principles

- PostgreSQL constraints are the final integrity boundary.
- Inventory changes occur in explicit transactions with row-level locking or conditional updates chosen for the access pattern.
- Holds have database-backed expiry and race-safe confirmation/release.
- Idempotency keys protect commands and simulated payment operations.
- Workers are retry-safe; outbox and reconciliation handle asynchronous workflows.
- Concurrency tests attempt oversell, duplicate requests, expiry/confirmation races and deadlock/timeout recovery.

## Status

Repository bootstrap. No application scaffold, payment integration, load test or production deployment is claimed. All fixtures and payment outcomes are synthetic.
