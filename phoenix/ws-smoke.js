// 5 VUs connect + join `bench`; VU 1 POSTs /broadcast once all have joined; every VU must receive the ping.
import ws from "k6/ws";
import http from "k6/http";
import { check } from "k6";
import { Counter } from "k6/metrics";
import { wsUrl, onOpen, parsePing } from "./k6-ws-adapter.js";

const HOST = __ENV.HOST || "bench-phoenix:8080";
const received = new Counter("pings_received");
export const options = { vus: 5, iterations: 5, thresholds: { checks: ["rate==1"], pings_received: ["count==5"] } };

export default function () {
  const T = 4242;
  let got = null;
  const res = ws.connect(wsUrl(HOST), {}, function (socket) {
    socket.on("open", () => onOpen(socket));
    socket.on("message", (data) => {
      const t = parsePing(data);
      if (t !== null) { got = t; received.add(1); socket.close(); }
    });
    if (__VU === 1) socket.setTimeout(() => {
      const r = http.post(`http://${HOST}/broadcast`, JSON.stringify({ t: T }), { headers: { "content-type": "application/json" } });
      check(r, { "broadcast 202": (x) => x.status === 202 });
    }, 2000);
    socket.setTimeout(() => socket.close(), 6000);
  });
  check(res, { "ws 101": (r) => r && r.status === 101 });
  check(got, { "ping received with t": (t) => t === T });
}
