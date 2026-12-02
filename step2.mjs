// node step2.mjs <wrk.out> <rate> <stats.txt>  -> one JSON line; exit 2 = stop stepping
import fs from "node:fs";
const [f, rate, statsF] = process.argv.slice(2);
const line = (fs.existsSync(f) ? fs.readFileSync(f, "utf8") : "").split("\n").find((l) => l.startsWith("RESULT "));
if (!line) { console.log(JSON.stringify({ rate: +rate, gen_failed: true })); process.exit(2); }
const w = JSON.parse(line.slice(7));
const toMiB = (s) => { const v = parseFloat(s); return s.includes("GiB") ? v * 1024 : s.includes("KiB") ? v / 1024 : v; };
let app = [], pg = [], mem = 0;
for (const l of (fs.existsSync(statsF) ? fs.readFileSync(statsF, "utf8") : "").split("\n")) {
  const [name, cpu, used] = l.split(/\s+/); if (!name) continue;
  if (name === "bench-pg") pg.push(parseFloat(cpu)); else { app.push(parseFloat(cpu)); mem = Math.max(mem, toMiB(used)); }
}
const avg = (a) => a.length ? Math.round(a.reduce((x, y) => x + y, 0) / a.length) : null;
const rps = w.reqs / w.secs, err = 100 * (w.non2xx + w.sockerr) / Math.max(1, w.reqs);
const r = { rate: +rate, rps: Math.round(rps), p50: w.p50, p95: w.p95, p99: w.p99, max: w.max, err: +err.toFixed(2),
  appCpu: avg(app), pgCpu: avg(pg), appMemMiB: Math.round(mem) };
console.log(JSON.stringify(r));
process.exit(r.p99 > 500 || r.err > 5 || rps < 0.9 * r.rate ? 2 : 0);
