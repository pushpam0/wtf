# Token + WS Server

- GET /token?userId=UID&role=member|trainer → returns 100ms auth token.
- WS ws://localhost:4000/ws → dev broadcast bus for chat/schedule/logs.

Run:
- cp .env.example .env
- npm i
- npm run dev
