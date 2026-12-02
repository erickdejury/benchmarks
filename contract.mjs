// Usage: node contract.mjs http://bench-<fw>:8080   (JWT_SECRET env, default "bench-secret")
import crypto from "node:crypto";

const base = process.argv[2];
const secret = process.env.JWT_SECRET || "bench-secret";
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
export function jwt(sub) {
  const h = b64({ alg: "HS256", typ: "JWT" });
  const p = b64({ sub: String(sub), iat: Math.floor(Date.now() / 1000), exp: Math.floor(Date.now() / 1000) + 86400 * 30 });
  const s = crypto.createHmac("sha256", secret).update(`${h}.${p}`).digest("base64url");
  return `${h}.${p}.${s}`;
}

let fails = 0;
const ok = (name, cond, detail) => {
  if (cond) console.log(`PASS ${name}`);
  else { fails++; console.log(`FAIL ${name} ${detail === undefined ? "" : JSON.stringify(detail).slice(0, 400)}`); }
};
async function req(method, path, { body, token } = {}) {
  const headers = { "content-type": "application/json" };
  if (token) headers.authorization = `Bearer ${token}`;
  const r = await fetch(base + path, { method, headers, body: body === undefined ? undefined : JSON.stringify(body) });
  let j = null; const t = await r.text();
  try { j = JSON.parse(t); } catch { j = t; }
  return { s: r.status, j };
}
const PART_KEYS = ["id", "store_id", "name", "sku", "brand", "price_cents", "currency", "stock"];
const isPart = (p) => p && PART_KEYS.every((k) => k in p) && Number(p.id) > 0 && typeof p.name === "string";

const tok = jwt(7);
let r;
r = await req("GET", "/health"); ok("health", r.s === 200 && r.j?.status === "ok", r);
r = await req("GET", "/parts/12345"); ok("part by id", r.s === 200 && isPart(r.j) && Number(r.j.id) === 12345 && r.j.sku === "SKU-0012345" && r.j.currency.trim() === "KES", r);
r = await req("GET", "/parts/999999999"); ok("part 404", r.s === 404 && r.j?.error === "not_found", r);
r = await req("GET", "/parts?brand=brand05&page=2");
ok("parts list", r.s === 200 && Number(r.j?.page) === 2 && Array.isArray(r.j?.data) && r.j.data.length === 20 &&
  r.j.data.every((p) => isPart(p) && p.brand === "brand05" && p.store && "city" in p.store && Number(p.store.id) === Number(p.store_id)) &&
  r.j.data.every((p, i, a) => i === 0 || Number(a[i - 1].id) > Number(p.id)), r);
r = await req("GET", "/parts?brand=brand05"); ok("parts list default page", r.s === 200 && Number(r.j?.page) === 1 && r.j.data.length === 20, r);
r = await req("GET", "/queries?n=20"); ok("queries n=20", r.s === 200 && Array.isArray(r.j) && r.j.length === 20 && r.j.every(isPart), r);
r = await req("GET", "/queries?n=500"); ok("queries clamp 50", r.s === 200 && Array.isArray(r.j) && r.j.length === 50, r?.j?.length);
r = await req("GET", "/queries"); ok("queries default 1", r.s === 200 && Array.isArray(r.j) && r.j.length === 1, r);

r = await req("POST", "/orders", { body: { part_id: 1, quantity: 1 } }); ok("order 401 no token", r.s === 401, r);
r = await req("POST", "/orders", { body: { part_id: 1, quantity: 1 }, token: tok + "x" }); ok("order 401 bad token", r.s === 401, r);
r = await req("POST", "/orders", { body: { part_id: 1, quantity: 11 }, token: tok }); ok("order 422 qty", r.s === 422 && r.j?.error === "invalid", r);
r = await req("POST", "/orders", { body: { part_id: "x", quantity: 1 }, token: tok }); ok("order 422 part", r.s === 422, r);
r = await req("POST", "/orders", { body: { part_id: 999999999, quantity: 1 }, token: tok }); ok("order 404", r.s === 404, r);
const before = (await req("GET", "/parts/4242")).j.stock;
r = await req("POST", "/orders", { body: { part_id: 4242, quantity: 3 }, token: tok });
ok("order 201", r.s === 201 && Number(r.j?.user_id) === 7 && Number(r.j?.part_id) === 4242 && r.j?.quantity === 3 && r.j?.status === "placed" && Number(r.j?.id) > 200000, r);
const after = (await req("GET", "/parts/4242")).j.stock;
ok("stock decremented", before - after === 3, { before, after });

r = await req("GET", "/me/orders"); ok("me/orders 401", r.s === 401, r);
r = await req("GET", "/me/orders", { token: tok });
ok("me/orders", r.s === 200 && Array.isArray(r.j?.data) && r.j.data.length === 20 && Number(r.j.data[0].part_id) === 4242 &&
  r.j.data.every((o, i, a) => typeof o.part_name === "string" && (i === 0 || Number(a[i - 1].id) > Number(o.id))), r);

r = await req("POST", "/broadcast", { body: { t: 1 } }); ok("broadcast 202", r.s === 202, r);

console.log(fails === 0 ? "ALL PASS" : `${fails} FAILED`);
process.exit(fails === 0 ? 0 : 1);
