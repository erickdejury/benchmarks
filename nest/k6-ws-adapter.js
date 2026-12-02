// Nest @nestjs/platform-ws gateway: JSON frames {event, data}. For legacy k6/ws sockets.
export function wsUrl(host) {
  return `ws://${host}/ws`;
}
export function onOpen(socket) {
  socket.send(JSON.stringify({ event: 'subscribe', data: 'bench' }));
}
export function parsePing(data) {
  try {
    const m = JSON.parse(data);
    return m && m.event === 'ping' && m.data && typeof m.data.t === 'number' ? m.data.t : null;
  } catch (_) {
    return null;
  }
}
