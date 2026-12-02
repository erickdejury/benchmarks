// 5 VUs connect + subscribe (legacy k6/ws); a sender POSTs /broadcast at 2s; every VU must get the ping.
import ws from 'k6/ws';
import http from 'k6/http';
import { Counter } from 'k6/metrics';
import * as adapter from './k6-ws-adapter.js';

const HOST = __ENV.HOST || 'bench-nest:8080';
const got = new Counter('pings_received');

export const options = {
  scenarios: {
    subs: { executor: 'per-vu-iterations', vus: 5, iterations: 1, exec: 'sub', maxDuration: '15s' },
    sender: { executor: 'per-vu-iterations', vus: 1, iterations: 1, exec: 'send', startTime: '2s' },
  },
  thresholds: { pings_received: ['count==5'] },
};

export function sub() {
  ws.connect(adapter.wsUrl(HOST), {}, function (socket) {
    socket.on('open', () => adapter.onOpen(socket));
    socket.on('message', (data) => {
      if (adapter.parsePing(data) === 4242) { got.add(1); socket.close(); }
    });
    socket.setTimeout(() => socket.close(), 6000);
  });
}

export function send() {
  const r = http.post(`http://${HOST}/broadcast`, JSON.stringify({ t: 4242 }), { headers: { 'content-type': 'application/json' } });
  if (r.status !== 202) throw new Error(`broadcast ${r.status}`);
}
