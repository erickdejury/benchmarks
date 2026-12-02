// Phoenix Channels, serializer V2 (JSON arrays: [join_ref, ref, topic, event, payload]). Legacy k6/ws socket.
export function wsUrl(host) {
  return `ws://${host}/socket/websocket?vsn=2.0.0`;
}

export function onOpen(socket) {
  socket.send(JSON.stringify(["1", "1", "bench", "phx_join", {}]));
  let ref = 1;
  socket.setInterval(() => {
    ref++;
    socket.send(JSON.stringify([null, String(ref), "phoenix", "heartbeat", {}]));
  }, 30000);
}

export function parsePing(data) {
  if (typeof data !== "string" || data.indexOf('"ping"') === -1) return null;
  const m = JSON.parse(data);
  return Array.isArray(m) && m[2] === "bench" && m[3] === "ping" ? m[4].t : null;
}
