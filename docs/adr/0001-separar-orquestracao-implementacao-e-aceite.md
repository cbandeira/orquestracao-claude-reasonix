# ADR-0001 — Separate orchestration, implementation and human acceptance

- Status: Accepted
- Date: 2026-08-27

## Context

A single agent that plans, implements, reviews and commits evaluates its own
work and can open the gate that is supposed to control it. It also reduces the
user's visibility into scope changes and into the moment when code becomes part
of the history.

## Decision

Split the flow across three authorities:

- the orchestrator plans and reviews;
- Reasonix implements and tests within the contract;
- the user accepts, validates in execution and integrates.

The orchestrator does not fix code during review. The worker does not review
or commit. `aif accept` remains an explicit action by the user.

## Consequences

- The verdict comes from a different model than the one that wrote the implementation.
- The user has to transfer the `/goal` between interfaces and trigger the gates.
- The process costs more turns, but makes scope, responsibility and failures
  more observable.
- Automating the whole cycle without preserving distinct authorities would go
  against this decision.
