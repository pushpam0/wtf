# ARCHITECTURE

This repo implements two Flutter apps (Guru = Member, Trainer) that work together locally with a small Node token + WebSocket server.

- guru_app: Member-facing flows (DK) — Chat, Schedule, Calls, Sessions
- trainer_app: Trainer-facing flows (Aarav) — Members, Chats, Requests, Sessions
- shared: Dart package with models, services, utils, widgets
- token_server: Node/Express server exposing 100ms token + room APIs and a dev WebSocket relay

Key Modules
- State: Riverpod providers per app; DI for services
- Navigation: go_router
- Models: User, Message, CallRequest, SessionLog, RoomMeta
- Services (shared/services):
  - AuthService (mock), ChatService (WS), CallService (100ms glue), LogService
  - RealtimeBus (web_socket_channel; web-safe)
  - HmsCallApi (HTTP to token server)
  - CallClient abstraction (stub on web; mobile impl placeholder)

Realtime Chat
- token_server hosts WS at ws://localhost:4000/ws (broadcast)
- Each app connects via RealtimeBus; ChatWsService filters per chatId
- Message schema: id, chatId, senderId, receiverId, text, createdAt, status

100ms Calls
- token_server provides:
  - GET /token?userId=&role= → returns 100ms auth token (requires .env)
  - POST /room { callRequestId } → create/get room; returns hmsRoomId
- shared/services/HmsCallApi calls token_server
- shared/services/CallClient decouples UI from SDK
  - StubCallClient used on web
  - MobileCallClient placeholder to be replaced with hmssdk_flutter

Scheduler (planned)
- Member selects slot (30-min blocks, next 3 days), creates CallRequest.pending
- Trainer approves/declines
  - On approve → token_server /room, persist RoomMeta, post system message to chat
  - Conflict detection: disallow overlapping approved slots

Session Logs (planned)
- On call end → write SessionLog (duration; notes/rating via post-call sheet)
- Filters: All / Last 7 days / This Month

Dev & Observability (planned)
- In-app DevPanel with environment, last 20 structured logs and clipboard copy
- Structured log tags: [AUTH] [CHAT] [SCHEDULE] [RTC]

Security
- .env.example provided; secrets not committed
- Logs mask secrets; token errors surfaced with actionable copy

Performance Targets
- Cold start ≤ 2.5s, WS latency ≤ 400ms (local), RTC join ≤ 4s
