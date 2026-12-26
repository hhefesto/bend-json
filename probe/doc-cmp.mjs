// node cmp.mjs rt.mjs ref.cjs file...: Doc.bend's Save of each file against
// the reference port in json_editor_save_test.cjs (parse, toText, saved)
import { pathToFileURL } from "node:url";
import fs from "node:fs";
const [mod, refSrc, ...files] = process.argv.slice(2);
const m = (await import(pathToFileURL(mod).href)).default;
const src = fs.readFileSync(refSrc, "utf8");
const a = src.indexOf("function parse(t)"), b = src.indexOf("// the index path of a key path");
const ref = new Function(src.slice(a, b) + "; return { parse, saved };")();
let same = 0, differ = 0;
for (const f of files) {
  let t = fs.readFileSync(f, "utf8");
  if (t.charCodeAt(0) === 0xfeff) t = t.slice(1);
  let want;
  try { JSON.parse(t); want = ref.saved(ref.parse(t)); } catch (e) { want = null; }
  const t0 = Date.now();
  const got = m.roundtrip(t);
  const ms = Date.now() - t0;
  if (want === null) { console.log(`notjson ${f}: bend says ${got.slice(0, 80)}`); continue; }
  if (got === want) { same++; console.log(`SAME ${ms}ms ${t.length} ${f}`); }
  else { differ++; let i = 0; while (i < got.length && got[i] === want[i]) i++;
    console.log(`DIFF ${f} at ${i}: got ${JSON.stringify(got.slice(i, i + 40))} want ${JSON.stringify(want.slice(i, i + 40))}`); }
}
console.log(`same ${same} differ ${differ}`);
