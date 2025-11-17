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
  if (!SUBDOMAIN || !ACCESS_KEY || !SECRET) return res.status(400).json({ error: 'HMS creds missing' });
  try {
    const name = `wtf_${callRequestId}`;
    const r = await fetch(`${base}/room`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-app-id': ACCESS_KEY,
        'x-app-secret': SECRET
      },
      body: JSON.stringify({ name })
    });
    const data = await r.json();
    if (!r.ok) return res.status(r.status).json(data);
    const room = { id: data.id || data.room_id || nanoid(), name };
    memory.rooms[callRequestId] = room;
    res.json(room);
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

      // Store some message types for replay (best-effort dev behavior)
      if (msg.type === 'chat') memory.messages.push(msg);
      if (msg.type === 'call_request') memory.callRequests.push(msg);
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
