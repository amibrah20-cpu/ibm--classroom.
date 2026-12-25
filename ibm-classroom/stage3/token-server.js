// IBM CLASSROOM Stage 3: secure LiveKit token service
// Run with Node.js 20+. Keep all secrets on the server.
import express from 'express';
import cors from 'cors';
import 'dotenv/config';
import { createClient } from '@supabase/supabase-js';
import { AccessToken } from 'livekit-server-sdk';

const app = express();
app.use(express.json({ limit: '10kb' }));
const allowedOrigins = (process.env.ALLOWED_ORIGINS || '').split(',').map(x => x.trim()).filter(Boolean);
app.use(cors({ origin(origin, cb) { if (!origin || allowedOrigins.length === 0 || allowedOrigins.includes(origin)) return cb(null, true); cb(new Error('Origin not allowed')); } }));
const supabase = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_ANON_KEY);
const required = ['SUPABASE_URL', 'SUPABASE_ANON_KEY', 'LIVEKIT_URL', 'LIVEKIT_API_KEY', 'LIVEKIT_API_SECRET'];
for (const key of required) if (!process.env[key]) throw new Error(`Missing environment variable: ${key}`);

app.post('/api/livekit-token', async (req, res) => {
  try {
    const auth = req.headers.authorization || '';
    const jwt = auth.startsWith('Bearer ') ? auth.slice(7) : '';
    if (!jwt) return res.status(401).json({ error: 'Sign in is required.' });
    const { data: { user }, error } = await supabase.auth.getUser(jwt);
    if (error || !user) return res.status(401).json({ error: 'Your session is invalid. Sign in again.' });
    const roomName = String(req.body?.roomName || '');
    const participantName = String(req.body?.participantName || 'Student').slice(0, 40);
    if (!/^[a-zA-Z0-9_-]{3,64}$/.test(roomName)) return res.status(400).json({ error: 'Invalid room code.' });

    // Only issue a short-lived token to a verified, authenticated account.
    // Add school/class membership checks here before production deployment.
    const token = new AccessToken(process.env.LIVEKIT_API_KEY, process.env.LIVEKIT_API_SECRET, {
      identity: user.id,
      name: participantName,
      ttl: '10m'
    });
    token.addGrant({ roomJoin: true, room: roomName, canPublish: true, canSubscribe: true, canPublishData: true });
    const jwtToken = await token.toJwt();
    res.json({ url: process.env.LIVEKIT_URL, token: jwtToken });
  } catch (e) {
    console.error('LiveKit token error:', e.message);
    res.status(500).json({ error: 'Could not prepare the call. Please try again.' });
  }
});
app.get('/health', (_req, res) => res.json({ ok: true, service: 'IBM CLASSROOM LiveKit token service' }));
const port = Number(process.env.PORT || 8787);
app.listen(port, () => console.log(`IBM CLASSROOM call token service listening on ${port}`));
