// k6 adapter for Laravel Rust Reverb (Pusher protocol), legacy k6/ws socket API.
// Reverb runs beside the HTTP server in the same container on port 8081 (see NOTES.md).
const APP_KEY = 'bench-key';

export function wsUrl(host) {
  const h = host.replace(/:\d+$/, '') + ':8081';
  return `ws://${h}/app/${APP_KEY}?protocol=7&client=k6&version=8.4.0`;
}

export function onOpen(socket) {
  socket.send(JSON.stringify({ event: 'pusher:subscribe', data: { channel: 'bench' } }));
  // Reverb closes connections that stay silent; Pusher clients ping every activity_timeout (30 s)...
  socket.setInterval(() => socket.send(JSON.stringify({ event: 'pusher:ping', data: {} })), 25000);
}

export function parsePing(data) {
  let msg;
  try { msg = JSON.parse(data); } catch (_) { return null; }
  if (!msg || msg.event !== 'ping' || msg.channel !== 'bench') return null;
  const payload = typeof msg.data === 'string' ? JSON.parse(msg.data) : msg.data;
  return typeof payload?.t === 'number' ? payload.t : null;
}
