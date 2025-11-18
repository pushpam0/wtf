# DECISIONS (ADRs)

This document records key technical decisions for the WTF Flutter AI-Native assessment.

## ADR #1 — State Management: Riverpod
- Status: Accepted
- Context: Two separate Flutter apps sharing models/services; need simple DI, testability, and low boilerplate.
- Decision: Use Riverpod (flutter_riverpod) for providers, dependency injection, and scoped state.
- Consequences:
  - Lightweight and compile-time safety
  - Easy to override in tests
  - Clear separation between UI/widgets and services

## ADR #2 — Storage: Local-first (Hive/SQLite) with in-memory stream layer
- Status: Accepted (phased)
- Context: Requirement for local-first UX and caching. Chat and scheduler need fast, live updates; persistence is required for reinstall/relauch flows.
- Decision: 
  - Phase 1 (current): In-memory stream layer + dev WebSocket relay for “live” feel, models are serialization-ready.
  - Phase 2 (next): Add Hive boxes (messages, requests, sessions, users) and simple DAOs; optionally SQLite if complex queries emerge.
- Consequences:
  - Phase 1 accelerates feature delivery (6h scope)
  - Clear migration path to Hive (adapters, background compaction) and/or SQLite for analytics

## ADR #3 — RTC Strategy: 100ms + Local Token Server
- Status: Accepted
- Context: Mandatory 100ms integration; local-first without cloud backend; need roles, pre-join flow, reconnection, and device toggles.
- Decision:
  - Provide a small Node token server at `token_server/` exposing:
    - `GET /token?userId=&role=` → returns 100ms auth token
    - `POST /room` → create/get room for a scheduled call request
    - `GET /health` → health check
  - Client side:
    - `HmsCallApi` in `shared/` to fetch token and manage room meta
    - `CallClient` abstraction to decouple UI from SDK
    - Web: Stub client for demo (no media in browser)
    - Mobile: Swap to `hmssdk_flutter` for real media, roles mapped (trainer/member)
- Consequences:
  - Web demo is functional (pre-join + UI controls) without actual streams; mobile can use real media quickly
  - Token/room lifecycle is documented and locally testable

## ADR #4 — Realtime Transport for Chat
- Status: Accepted
- Context: Need a simple, local-first real-time feel across two apps.
- Decision: Use a lightweight WS broadcast (node `ws`) with `web_socket_channel` on Flutter. `ChatWsService` filters and updates a stream per chatId.
- Consequences:
  - Meets latency expectations for the demo
  - Easy to replace with pub/sub or backend later

## ADR #5 — Navigation: go_router
- Status: Accepted
- Context: Clean, declarative routing with simple route table.
- Decision: Use `go_router` for both apps.
- Consequences:
  - Straightforward deep linking & navigation patterns

## ADR #6 — Linting & Commits
- Status: Accepted
- Context: Quality gates require lint clean and conventional commits.
- Decision: Use `flutter_lints` with “No issues” target; follow Conventional Commits (`feat:`, `fix:`, `docs:` …).
- Consequences:
  - Consistent style and easier review

## ADR #7 — AI-Native Workflow & Evidence
- Status: Accepted
- Context: Non-negotiable requirement for AI usage proof.
- Decision: Maintain `AI_LEDGER.md` with prompts, outputs, and commit references.
- Consequences:
  - Transparent AI usage trail for reviewers
