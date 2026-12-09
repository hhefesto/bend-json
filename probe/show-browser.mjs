// probe/show-browser.mjs: probe/show.mjs's check in a real browser page,
// WebKit's and Chromium's (Playwright's, from nixpkgs). By hand:
// probe/show-browser.sh.
//
//   node probe/show-browser.mjs PLAYWRIGHT_CORE DIR   (DIR: json.mjs and show.mjs)
import { createServer } from "node:http";
import { readFileSync, existsSync } from "node:fs";
import { join } from "node:path";
const [core, dir] = process.argv.slice(2);
const server = createServer((q, a) => {
  const p = q.url === "/" ? null : join(dir, q.url.slice(1));
  if (!p) { a.writeHead(200, { "Content-Type": "text/html" }); a.end("<!doctype html><title>show</title>"); return; }
  if (!existsSync(p)) { a.writeHead(404); a.end(); return; }
  a.writeHead(200, { "Content-Type": "text/javascript" }); a.end(readFileSync(p));
});
await new Promise((ok) => server.listen(0, "127.0.0.1", ok));
const url = "http://127.0.0.1:" + server.address().port + "/";
const pw = await import(core + "/index.mjs");
let bad = 0;
for (const engine of ["webkit", "chromium"]) {
  const b = await pw[engine].launch({ headless: true });
  const p = await b.newPage();
  await p.goto(url);
  const r = await p.evaluate(async () => {
    const { check } = await import("/show.mjs");
    return check((await import("/json.mjs")).default);
  });
  console.log(engine + ": " + r.line);
  if (!r.ok) bad++;
  await b.close();
}
server.close();
process.exit(bad);
