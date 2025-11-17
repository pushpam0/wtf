# AI Ledger

This document logs all meaningful AI-assisted steps, prompts, and outputs used to build this repo. Each entry includes the tool used, intent, prompt (or summary), output snippet, and where it was applied.

Format per entry
- Prompt #: <sequential>
- Tool: ChatGPT/Copilot/Gemini/…
- Intent: <short description>
- Prompt:
  """
  <prompt or summarized instructions>
  """
- Output snippet:
  """
  <selected snippet or link>
  """
- Applied in commit(s): <hash or description>
- Notes: <what changed/kept/modified>

---

## Entries

1) Prompt #1 — Monorepo scaffold + architecture files
- Tool: ChatGPT
- Intent: Create two Flutter apps (guru_app/trainer_app), a shared package, and a local token+WS server.
- Prompt:
  """
  Scaffold monorepo with two apps, a shared package, and Node token server. Add README, DECISIONS, ARCHITECTURE, Makefile.
  """
- Output snippet:
  """
  Directory plan and initial files. Token server endpoints /health, /token, /room with WS /ws broadcast.
  """
- Applied in commit(s): scaffold monorepo, token server, shared package, DX files
- Notes: Adjusted ports/paths for local-first developer flow.

2) Prompt #2 — Shared models and services
- Tool: ChatGPT
- Intent: Add required data models and service abstractions.
- Prompt:
  """
  Create models: User, Message, CallRequest, SessionLog, RoomMeta. Create services: AuthService, ChatService, CallService, LogService. Provide a RealtimeBus.
  """
- Output snippet: model classes and service interfaces
- Applied in commit(s): add shared models/services/utils/widgets
- Notes: Kept models minimal and JSON-friendly.

3) Prompt #3 — WebSocket chat baseline across apps
- Tool: ChatGPT
- Intent: Implement web-safe RealtimeBus and ChatWsService; wire basic chat screens and routes.
- Prompt:
  """
  Implement ChatWsService using RealtimeBus (web_socket_channel). Wire chat UI for both apps with Riverpod and go_router.
  """
- Output snippet: chat bubbles UI with timeAgo
- Applied in commit(s): guru/trainer chat screens + providers
- Notes: Switched from dart:io WebSocket to web_socket_channel for web.

4) Prompt #4 — 100ms token server + API helper
- Tool: ChatGPT
- Intent: Add Node token server endpoints and shared HmsCallApi client.
- Prompt:
  """
  Implement /token (100ms proxy) and /room (create/get). Add shared/lib/services/hms_call_service.dart to call it.
  """
- Output snippet: HmsCallApi with fetchToken and createOrGetRoom
- Applied in commit(s): token server and shared API
- Notes: Safe fallback when .env missing; apps show actionable error.

5) Prompt #5 — Pre-join & in-call screens (stub client)
- Tool: ChatGPT
- Intent: Add CallClient abstraction and stub clients to support Chrome; add CallScreen in both apps.
- Prompt:
  """
  Create CallClient interface with join/leave/toggles and state stream. Provide StubCallClient (web) and MobileCallClient placeholder. Add CallScreen with pre-join and in-call UI.
  """
- Output snippet: CallClient + CallScreen
- Applied in commit(s): add call screens and providers for both apps
- Notes: Analyzer clean; ready to swap hmssdk_flutter on mobile.

6) Prompt #6 — Dev fixes and analyzer passes
- Tool: ChatGPT
- Intent: Resolve analyzer issues and web Platform checks.
- Prompt:
  """
  Fix Platform use for web (kIsWeb), tidy exports, remove unused imports, ensure analyzer passes.
  """
- Output snippet: analyzer “No issues found!”
- Applied in commit(s): fixes across shared/services and app providers
- Notes: Web-safe implementation confirmed.

7) Debugging with AI — Chrome Platform exceptions
- Tool: ChatGPT
- Error:
  """
  Unsupported operation: Platform._operatingSystem (web)
  """
- Steps:
  - Guard Platform with kIsWeb and use localhost for WS on web
  - Replace dart:io WebSocket with web_socket_channel
- Result: Web run succeeded, chat and call screens rendered.

8) Debugging with AI — Token server 400 without creds
- Tool: ChatGPT
- Error context: /token returns 400 when HMS creds missing
- Steps: Verified /health; documented adding .env and restart
- Result: Clear fallback UI; ready to accept valid creds.

9) Refactor with AI — Services barrel and exports
- Tool: ChatGPT
- Before: Incorrect export syntax
- After: Proper exports for call_client.dart and hms_call_service.dart
- Result: Analyzer passes

10) Planned — Scheduler + 100ms room meta + system messages
- Tool: ChatGPT (upcoming)
- Plan:
  - Approve flow -> POST /room (save room meta), push system message, conflict checks.
  - Add filters and session logging post-call.
