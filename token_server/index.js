import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import fetch from 'node-fetch';
import { WebSocketServer } from 'ws';
import { nanoid } from 'nanoid';

dotenv.config();
const app = express();
app.use(cors());
app.use(express.json());
const PORT = process.env.PORT || 4000;

// In-memory dev stores (also mirrored as simple logs)
const memory = {
  messages: [],
  callRequests: [],
  rooms: {}, // key: callRequestId → { id, name }
  sessions: []
};

const SUBDOMAIN = process.env.HMS_SUBDOMAIN;
const ACCESS_KEY = process.env.HMS_ACCESS_KEY;
const SECRET = process.env.HMS_SECRET;

const base = SUBDOMAIN ? `https://prod-in.100ms.live/hmsapi/${SUBDOMAIN}.app.100ms.live/api` : null;

app.get('/health', (_, res) => res.json({ ok: true }));

app.get('/token', async (req, res) => {
  const { userId, role } = req.query;
  if (!userId || !role) return res.status(400).json({ error: 'userId and role required' });
  if (!SUBDOMAIN || !ACCESS_KEY || !SECRET) {
    return res.status(400).json({ error: 'HMS creds missing. Fill token_server/.env' });
  }
  try {
    const r = await fetch(`${base}/token`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-app-id': ACCESS_KEY,
        'x-app-secret': SECRET
      },
      body: JSON.stringify({ user_id: String(userId), role: String(role) })
    });
    const data = await r.json();
    if (!r.ok) return res.status(r.status).json(data);
    res.json(data);
  } catch (e) {
    res.status(500).json({ error: String(e) });
  }
});

app.post('/room', async (req, res) => {
  const { callRequestId } = req.body || {};
  if (!callRequestId) return res.status(400).json({ error: 'callRequestId required' });
  if (memory.rooms[callRequestId]) return res.json(memory.rooms[callRequestId]);

  const name = `wtf_${callRequestId}`;

  // Dev-friendly behavior: if HMS creds missing or request fails, return a mock room so the flow continues.
  if (!SUBDOMAIN || !ACCESS_KEY || !SECRET) {
    const room = { id: nanoid(), name, mock: true };
    memory.rooms[callRequestId] = room;
    return res.json(room);
  }

  try {
    const r = await fetch(`${base}/room`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-app-id': ACCESS_KEY,
        'x-app-secret': SECRET
      },
      body: JSON.stringify({ name })
    });
    let data; try { data = await r.json(); } catch { data = {}; }
    if (!r.ok) {
      // Fallback to mock
      const room = { id: nanoid(), name, upstreamStatus: r.status };
      memory.rooms[callRequestId] = room;
      return res.json(room);
    }
    const room = { id: data.id || data.room_id || nanoid(), name };
    memory.rooms[callRequestId] = room;
    res.json(room);
  } catch (e) {
    const room = { id: nanoid(), name, error: String(e) };
    memory.rooms[callRequestId] = room;
    res.json(room);
  }
});

// Return call requests stored in memory for visibility; filter by userId if provided
app.get('/requests', (req, res) => {
  const userId = req.query.userId;
  let list = memory.callRequests;
  if (userId) {
    list = list.filter((r) => r.memberId === userId || r.trainerId === userId);
  }
  res.json(list);
});

// Dev helper: emit a WS message via HTTP for quick testing
app.post('/emit', (req, res) => {
  try {
    const msg = req.body || {};
    if (!msg.type) return res.status(400).json({ error: 'type required' });
    if (!msg.id) msg.id = nanoid();
    msg.serverTs = Date.now();
    if (msg.type === 'call_request') {
      // upsert
      const i = memory.callRequests.findIndex((r) => r.id === msg.id);
      if (i === -1) memory.callRequests.push(msg); else memory.callRequests[i] = { ...memory.callRequests[i], ...msg };
    }
    if (msg.type === 'call_status') {
      const i = memory.callRequests.findIndex((r) => r.id === msg.id);
      if (i !== -1) memory.callRequests[i] = { ...memory.callRequests[i], status: msg.status, reason: msg.reason };
      else memory.callRequests.push({ id: msg.id, status: msg.status, reason: msg.reason, serverTs: msg.serverTs });
    }
    if (msg.type === 'chat') memory.messages.push(msg);

    wss.clients.forEach((client) => {
      try { client.send(JSON.stringify(msg)); } catch (_) {}
    });
    res.json({ ok: true, sent: msg });
  } catch (e) {
    res.status(500).json({ error: String(e) });
  }
});

const server = app.listen(PORT, () => {
  console.log(`Token/WS server on http://localhost:${PORT}`);
});

const wss = new WebSocketServer({ server, path: '/ws' });

wss.on('connection', (ws) => {
  ws.on('message', (raw) => {
    try {
      const msg = JSON.parse(raw.toString());
      // Stamp id/timestamp server-side
      if (!msg.id) msg.id = nanoid();
      msg.serverTs = Date.now();

      // Dev logs for visibility
      if (msg.type === 'call_request' || msg.type === 'call_status') {
        console.log('[WS]', msg.type, msg);
      }

      // Store and upsert for replay
      if (msg.type === 'chat') memory.messages.push(msg);
      if (msg.type === 'call_request') {
        const i = memory.callRequests.findIndex((r) => r.id === msg.id);
        if (i === -1) memory.callRequests.push(msg); else memory.callRequests[i] = { ...memory.callRequests[i], ...msg };
      }
      if (msg.type === 'call_status') {
        const i = memory.callRequests.findIndex((r) => r.id === msg.id);
        if (i !== -1) memory.callRequests[i] = { ...memory.callRequests[i], status: msg.status, reason: msg.reason };
        else memory.callRequests.push({ id: msg.id, status: msg.status, reason: msg.reason, serverTs: msg.serverTs });
      }
      if (msg.type === 'session_log') memory.sessions.push(msg);

      // Broadcast to all
      wss.clients.forEach((client) => {
        try { client.send(JSON.stringify(msg)); } catch (_) {}
      });
    } catch (e) {
      // ignore invalid payloads
    }
  });
});
