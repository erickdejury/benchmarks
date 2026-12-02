// 5 VUs connect + subscribe; VU 1 POSTs /broadcast after 2 s; every VU must receive the ping.
import ws from 'k6/ws';
import http from 'k6/http';
import { check } from 'k6';
import { Counter } from 'k6/metrics';
import * as adapter from './k6-ws-adapter.js';

const HOST = __ENV.HOST || 'bench-laravel-rust:8080';
const received = new Counter('pings_received');
export const options = { scenarios: { smoke: { executor: 'per-vu-iterations', vus: 5, iterations: 1 } }, thresholds: { pings_received: ['count==5'] } };

export default function () {
  const T = 4242;
  let got = false;
  const res = ws.connect(adapter.wsUrl(HOST), {}, function (socket) {
    socket.on('open', () => adapter.onOpen(socket));
    socket.on('message', (data) => {
      if (adapter.parsePing(data) === T) { got = true; received.add(1); socket.close(); }
    });
    if (__VU === 1) {
      socket.setTimeout(() => {
        const r = http.post(`http://${HOST}/broadcast`, JSON.stringify({ t: T }), { headers: { 'content-type': 'application/json' } });
        check(r, { 'broadcast 202': (x) => x.status === 202 });
      }, 2000);
    }
    socket.setTimeout(() => socket.close(), 6000);
  });
  check(res, { 'ws 101': (r) => r && r.status === 101 });
  check(got, { 'ping received': (g) => g === true });
}
