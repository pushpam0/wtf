# WTF Flutter Test — Guru & Trainer (Local-First, AI-Native)

This monorepo contains two Flutter apps that work locally together, plus a tiny token + WebSocket server:

- guru_app (Member)
- trainer_app (Trainer)
- shared (package with models/services/utils/widgets)
- token_server (Node/Express + WS dev server; 100ms proxy)

Status
- Chat: working via local WebSocket bus (Chrome-ready)
- Video Call: pre-join + in-call UI wired; token flow via local server
  - Web uses a stub client (no media stream in browser). On mobile we can swap to hmssdk_flutter for real media.
- AI Ledger: AI_LEDGER.md logs AI-assisted steps

Prerequisites
- Flutter 3.24+
- Node 18+
- Chrome (for quick dev) or Android emulator/device (for future hmssdk_flutter)

Quick Start
1) Install and start the token server
   ```bash
   cd token_server
   npm i
   npm run dev
   ```
   - Health check: http://localhost:4000/health → `{ ok: true }`
   - Token (requires 100ms creds; otherwise returns 400):
     ```bash
     curl "http://localhost:4000/token?userId=dk&role=member"
     ```

2) Run the apps (new terminals)
   - Guru App (Member)
     ```bash
     cd guru_app
     flutter run -d chrome
     ```
   - Trainer App
     ```bash
     cd trainer_app
     flutter run -d chrome
     ```

3) Manual test (current build)
   - Trainer: Open app → Home
   - Guru: Home → "Chat with Trainer" → send a message
   - Switch to Trainer → Chats → reply (messages sync within ~400ms)
   - Video (demo): In both apps, Home → "Join Call (demo)"
     - Without 100ms creds, Join triggers a clear error (token missing)
     - With creds (see below), Join will succeed and UI updates (stub on web)

100ms Integration (enable tokens)
- Create `token_server/.env` using `.env.example`:
  ```env
  PORT=4000
  HMS_SUBDOMAIN=your-subdomain
  HMS_ACCESS_KEY=your-app-access-key
  HMS_SECRET=your-app-secret
  ```
- Restart the server:
  ```bash
  cd token_server
  npm run dev
  ```
- Verify token issuance:
  ```bash
  curl "http://localhost:4000/token?userId=dk&role=member"
  ```

Tech Overview
- State: Riverpod
- Navigation: go_router
- Realtime: token_server WS broadcast; clients filter and persist
- Shared models: User, Message, CallRequest, SessionLog, RoomMeta
- Services: AuthService, ChatService, CallService, LogService
- WebSocket: web_socket_channel (web-safe)
- Video: CallClient abstraction (stub client on web); HmsCallApi for token/room

Repository Structure
```
wtf_flutter_test/
├─ token_server/           # 100ms proxy + dev WS bus
├─ shared/                 # package with models/services/utils/widgets
├─ guru_app/               # Member app (primary #1769E0)
└─ trainer_app/            # Trainer app (primary #E50914)
```

Scripts
- Analyze
  ```bash
  flutter analyze .
  ```
- Format
  ```bash
  flutter format .
  ```

AI-Native Evidence
- See AI_LEDGER.md for prompts, outputs, and applied commits. New entries will be appended as we implement scheduler, 100ms room lifecycle, session logs, and polish.

Roadmap (next steps)
- Scheduler (request/approve/decline), conflict checks, and system messages
- 100ms: room create/get on approval and real media via hmssdk_flutter on mobile
- Session logs with post-call rating/notes and filters
- DevPanel (logs and env), structured log tags [AUTH][CHAT][SCHEDULE][RTC]
- ADR updates and demo video recording

Troubleshooting
- Platform errors in Chrome: ensured kIsWeb guards and web_socket_channel usage
- Token returns 400: add 100ms creds in token_server/.env and restart server
- Only Chrome devices visible:
  ```bash
  flutter devices
  flutter emulators
  flutter emulators --launch <id>
  ```
