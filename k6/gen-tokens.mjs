import crypto from "node:crypto";
import fs from "node:fs";
const secret = "bench-secret", b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
const now = Math.floor(Date.now() / 1000), out = [];
for (let i = 1; i <= 1000; i++) {
  const h = b64({ alg: "HS256", typ: "JWT" }), p = b64({ sub: String(i), iat: now, exp: now + 86400 * 30 });
  out.push(`${h}.${p}.${crypto.createHmac("sha256", secret).update(`${h}.${p}`).digest("base64url")}`);
}
fs.writeFileSync(new URL("./tokens.json", import.meta.url), JSON.stringify(out));
fs.writeFileSync(new URL("./tokens.txt", import.meta.url), out.join("
") + "
");
