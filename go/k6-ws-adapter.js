// gorilla/websocket hub on the HTTP port: JSON frames {"event","data"}. Legacy k6/ws socket.
export function wsUrl(host) {
  return `ws://${host}/ws`;
}

export function onOpen(socket) {
  socket.send(JSON.stringify({ event: "subscribe", data: "bench" }));
}

export function parsePing(data) {
  if (typeof data !== "string" || data.indexOf('"ping"') === -1) return null;
  const m = JSON.parse(data);
  return m && m.event === "ping" ? m.data.t : null;
}
