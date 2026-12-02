// k6 run -e HOST=bench-x:8080 -e N=1000 ws.js   (adapter mounted at /k6/adapter.js)
import ws from "k6/ws";
import http from "k6/http";
import { sleep } from "k6";
import { Trend, Counter } from "k6/metrics";
import * as A from "/k6/adapter.js";

const HOST = __ENV.HOST, N = Number(__ENV.N || 1000), PINGS = 20, WAIT = 40, HOLD = WAIT + PINGS + 15;
const lat = new Trend("fanout_ms", true), got = new Counter("pings_received"), opened = new Counter("ws_opened");

export const options = {
  scenarios: {
    clients: { executor: "per-vu-iterations", vus: N, iterations: 1, maxDuration: `${HOLD + 30}s`, exec: "client" },
    sender: { executor: "per-vu-iterations", vus: 1, iterations: 1, startTime: `${WAIT}s`, maxDuration: "60s", exec: "sender" },
  },
  summaryTrendStats: ["avg", "med", "p(95)", "p(99)", "max"],
};

export function client() {
  ws.connect(A.wsUrl(HOST), {}, function (socket) {
    socket.on("open", () => { opened.add(1); A.onOpen(socket); });
    socket.on("message", (d) => { const t = A.parsePing(d); if (t !== null && t !== undefined) { lat.add(Date.now() - Number(t)); got.add(1); } });
    socket.setTimeout(() => socket.close(), HOLD * 1000);
  });
}

export function sender() {
  for (let i = 0; i < PINGS; i++) {
    http.post(`http://${HOST}/broadcast`, JSON.stringify({ t: Date.now() }), { headers: { "content-type": "application/json" } });
    sleep(1);
  }
}
