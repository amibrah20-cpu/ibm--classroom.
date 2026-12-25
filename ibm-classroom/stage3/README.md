# IBM CLASSROOM — Stage 3: IBM Connect

This stage adds a LiveKit-based live voice/video call interface, microphone and camera controls, screen sharing, and a small secure server that issues short-lived room tokens.

## What works in this stage
- Live call page in the website (`Live calls` in the sidebar).
- Join a room using a class/room code, with camera or audio-only.
- Microphone mute/unmute and camera on/off.
- Screen sharing where the browser/device supports it.
- Participant video tiles and disconnect handling.
- Token service verifies the Supabase access token before issuing LiveKit room access.

## Required setup (not live until completed)
1. Keep the existing Stage 2 Supabase project and database setup.
2. Create a LiveKit Cloud project at https://cloud.livekit.io/ and copy its WebSocket URL, API key and API secret.
3. Deploy this `stage3` folder as a Node.js service (Node 20+). Run `npm install`, copy `.env.example` to `.env`, and fill in all values. Never commit `.env` or expose `LIVEKIT_API_SECRET` in the website.
4. Set `ALLOWED_ORIGINS` to the exact HTTPS origin of your hosted IBM CLASSROOM site.
5. Deploy the service and note its HTTPS endpoint, for example `https://your-api.example/api/livekit-token`.
6. Create `supabase-config.js` in the website root if it does not already exist, with the existing Supabase URL and anon key as documented in the main README.
7. Add the call endpoint configuration to `supabase-config.js` (same file, despite the filename):

```js
window.IBM_SUPABASE_CONFIG = {
  url: 'https://YOUR_PROJECT.supabase.co',
  anonKey: 'YOUR_SUPABASE_ANON_PUBLIC_KEY'
};
window.IBM_CALL_CONFIG = {
  tokenEndpoint: 'https://YOUR_API_HOST/api/livekit-token'
};
```

8. Host the website on HTTPS. Sign in with a verified account, open **Live calls**, enter a room code and join. Other signed-in participants can join with the same code.

## Important production work before inviting a class
- The token endpoint currently verifies login but intentionally leaves class-membership authorization as a TODO. Add a server-side check that the signed-in user belongs to the requested class/room before allowing access.
- Add rate limits, abuse reporting, blocking, teacher moderation, room expiry and audit logs.
- Do not allow public unauthenticated room joins. Share room codes privately.
- Ask for permission before enabling cameras or screen sharing. Recording is not included.
- Because students may be minors, obtain school/parent approval and set appropriate privacy, safeguarding and retention policies before launch.
- LiveKit usage, hosting and SMS delivery may incur costs depending on provider plans.

## Limitations
This is integration-ready code, not a hosted production service. Real calls will not connect until LiveKit and the token service are configured and deployed. The browser loads the LiveKit client from `esm.sh`, so an internet connection is required.
