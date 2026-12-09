// probe/show.mjs: js.show (the loop) against js.show.spec (the recursive
// definition) on 3000 random values read by js.parse, and on a list of 4000
// records of 2,500 characters each (14.6 MB), which js.show writes back as
// it was read while js.show.spec runs out of JavaScript stack. Runs in node,
// or in a browser page (probe/show-browser.sh: WebKit and Chromium).
//
//   bend Json.bend -o json.mjs && node probe/show.mjs ./json.mjs
export function check(J) {
  let seed = 7;
  const rnd = (n) => { seed = (seed * 1103515245 + 12345) >>> 0; return seed % n; };
  const chars = ["a", "\"", "\\", "\n", "\t", "\b", "\f", "\u0001", "\u001f", "é", "😀", " ", "/", " ", "<"];
  const str = () => { let s = ""; for (let i = rnd(12); i > 0; i--) s += chars[rnd(chars.length)]; return s; };
  const val = (d) => {
    const k = rnd(d > 3 ? 4 : 7);
    if (k === 0) return "null";
    if (k === 1) return rnd(2) ? "true" : "false";
    if (k === 2) return ["0", "-12", "3.25", "1e5", "-0.5E-3", "123456789012345678901"][rnd(6)];
    if (k === 3) return JSON.stringify(str());
    if (k === 4 || k === 5) { const n = rnd(5), xs = []; for (let i = 0; i < n; i++) xs.push(val(d + 1)); return "[" + xs.join(",") + "]"; }
    const n = rnd(5), ps = [];
    for (let i = 0; i < n; i++) ps.push(JSON.stringify(str()) + ":" + val(d + 1));
    return "{" + ps.join(",") + "}";
  };
  let same = 0, differ = 0;
  for (let i = 0; i < 3000; i++) {
    const j = J["js.parse"](val(0));
    if (j.$ !== "Some") { differ++; continue; }
    if (J["js.show"](j.value) === J["js.show.spec"](j.value)) same++; else differ++;
  }
  const big = "[" + Array.from({ length: 4000 }, (_, i) => JSON.stringify({ id: i, name: "Paciente " + i, historia: "x\"y\\z\n".repeat(400) })).join(",") + "]";
  const bj = J["js.parse"](big).value;
  let back = "";
  try { back = J["js.show"](bj); } catch (e) { back = "threw " + e.constructor.name; }
  let spec = "wrote it";
  try { J["js.show.spec"](bj); } catch (e) { spec = "threw " + e.constructor.name; }
  const ok = differ === 0 && back === big;
  return { ok, line: (ok ? "show ok" : "show WRONG") + ": " + same + " random values the same, " + differ + " not; " + big.length + " characters written back " + (back === big ? "as read" : "WRONG (" + back.slice(0, 40) + ")") + "; the recursive one " + spec };
}
if (typeof process !== "undefined" && process.argv?.[1]?.endsWith("show.mjs")) {
  const { pathToFileURL } = await import("node:url");
  const { resolve } = await import("node:path");
  const r = check((await import(pathToFileURL(resolve(process.argv[2])).href)).default);
  console.log(r.line);
  process.exit(r.ok ? 0 : 1);
}
