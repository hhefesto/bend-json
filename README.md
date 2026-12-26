# json: JSON in Bend (aeson, scientific, vector)

**What it means.** A JSON value is null, a truth value, a number (a decimal,
as written: sign, integer digits, fraction digits, exponent; aeson's
Scientific), a string (code points), an array (a list of values) or an
object (a finite map from strings to values, held as its keys and values in
two lists). `js.show` writes a value as aeson writes one; `js.parse` reads
JSON text (RFC 8259) back, one character at a time (`js.step`, a fold over
the text).

`js.show.spec` is what `js.show` means (js.items: one call deeper for each
value and each character); `js.show` writes the same text in loops (each
piece reversed onto what is written, the whole reversed once), so its depth
is the value's nesting, not its size: a browser's JavaScript stack takes a
list of thousands of records (`probe/show.mjs`: 4,000 records of 2,500
characters, 14.6 MB, written back as read; the recursive one runs out of
Chromium's and node's stack).

`js.aeson(j)` is what aeson's `encode` writes of the value it decodes from
j's text: keys by name (KeyMap is a Map; of a repeated key, the last) and
each number as aeson writes the Scientific its parser makes (coefficient:
the digits written; exponent: the written one less the fraction's
length): a whole number with that exponent from 0 to 1024 as its digits
and zeros (`1E+30`, `15e2`), otherwise Data.Scientific's Generic text of
the normalized digits (`1.50` is `1.5`, `0.015` is `1.5e-2`, `120e-1` is
`12.0`). `probe/Encode.bend` holds the cases.

A shape (`Codec.bend`, `js.Sh`) describes a type: `js.Val(s)` is the type
(a function on the description, where aeson has a type class), `js.to(s, v)`
its JSON as aeson's generic instances make it (fields by name, `Maybe` as
null, a two-constructor sum as `{"contents":..,"tag":..}`), `js.from(s, j)`
the value read back.

**Aeson's words** (`Codec.bend`, `js.ae.*`): what aeson says when a body is
not the JSON a reader written with `withObject`, `.:` and `.:?` (Text
fields) wants, as servant answers it (400): `js.ae.read` (blank text, a
value with more after it, text that is not JSON from its first character),
`js.ae.object` (withObject NAME: expected Object, but encountered ...),
`js.ae.field` (.:: key not found, or not a String, at aeson's path:
`$.key` or `$['key']`), `js.ae.field.may` (.:?), `js.ae.fields.may`,
`js.ae.has`. `probe/Words.bend`: 32 bodies, each told as docxty's Haskell
backend (aeson 2) told it (`probe/words.expected`). Malformed JSON further
in is told as not valid, or as "not enough input" when the text ends inside
a value, without what aeson adds it expected there.

**A request's body, as aeson 2.2 reads it** (`Aeson.bend`, `ae.*`;
`Shape.bend`, `sh.*`; `Int.bend`, `in.*`). `Aeson.bend` is aeson's
`eitherDecode` on a body's bytes with the decoders its generic `FromJSON`
instances are made of (a record's field, a Maybe, a list, Text, Bool, the
bounded integers), and, when the body does not read, aeson's own words for
why, as servant answers them (400): its tokenizer's ("Unexpected
end-of-input, expecting :"), or "Error in $.key: parsing T(C) failed, ...".
`Shape.bend` is a body's type as a value (`sh.T`: a record with its Haskell
name and its fields in the order declared, a Maybe, a list, an enum of
nullary constructors, a sum of constructors with no field or one (an object
with "tag" and "contents"), a UTCTime, Text, Bool, Int, Int64, Double) and `sh.read(t,
bytes)`: the body normalized (the declared fields only, in order; a missing
Maybe null; an integer as its digits), or aeson's words. bend-route reads a
route's JSON body with it (`rt.Json`). `Int.bend` is a 64-bit integer held
as its digits (a Nat past 2^48-1 stops a Bend program), read as aeson and
http-api-data read one; it is bend-pg's `Int.bend`, here because both
readers need it and bend-pg depends on this library. Written for directo
(`Aeson.bend`) and xpsOasis (`Shape.bend`), whose comparisons against their
Haskell backends check them (xpsOasis: `server/test/cases/*.txt`).

`Real.bend`: a time as the Double Haskell writes (`rl.time(secs, ns)`): the
Double nearest secs + ns/10^9, ties to even, and of the decimals that read
back as it the shortest, the nearest (floatToDigits), with a 16-bit-limb
bignum where Bend's Nat (2^48) is too small.

`Double.bend` (`db.*`): GHC's Double, for a page that draws what a Reflex
page drew (xpsOasis's dashboard: its charts' coordinates). `db.add`,
`db.sub`, `db.mul`, `db.div` worked out exactly on 16-bit-limb naturals
and rounded to the nearest, ties to even (IEEE 754); `db.cos`, `db.sin`
correctly rounded (a Taylor series in fixed point at 2^-200); `db.fixed(d,
x)`, Haskell's `showFFloat (Just d) x` (floatToDigits, then roundTo);
`db.read(s)`, the Double nearest a number's text, as `read` makes it.
No subnormals, infinities or NaN. glibc's cos and sin, which GHC calls, are
not always correctly rounded (1 ulp off on 1 of the probe's 344 angles):
there this module gives the nearest. `probe/double-oracle.hs` (runghc)
writes `probe/Double.bend` and the answers GHC gives,
`probe/double.expected` (2782 cases); Bend's run and node's give them all.

**A document as written** (`Doc.bend`, `jd.*`): for an editor of JSON
files, a tree that keeps a number as the text the file wrote (`1.928e+06`,
`1385.0`), an object's members in the file's order, duplicates included,
and strings unescaped (a `\u` pair joined, a lone surrogate U+FFFD).
`jd.parse(s)`: RFC 8259 strictly, or where it stops being JSON (offset in
characters, line, column, what was expected); `jd.text(eol, n)` and
`jd.save(eol, n)`, the tree written back as AAnalyzer's
JSONReaderAndEditor writes it (two spaces per level, one member per line,
empty containers on one line; `\b \f \n \r \t` named, other control
characters `\u00xx`, everything else as itself); `jd.at`, `jd.modify`,
`jd.delete` by a path of child indices. The port of the reading and writing
half of aanalyzer-frontend-reflex's JsonDoc.hs. `probe/Doc.bend`: 26 cases
worked by hand from the Haskell; `probe/DocRt.bend` with
`probe/doc-cmp.mjs` writes each of 17 project files (.filj) and two
synthetic ones of 170 KB as that frontend's test port of the reference
writes them (`json_editor_save_test.cjs`): all the same. The reader keeps
the text it reads flat in a JavaScript build (white space is dropped, not
consed again): 88 KB in 0.3 s, 170 KB in 0.7 s in node, on its default
stack. Reading is one pass over the text, not split across cores.

**Checked.** `probe/Aeson.bend` reads aeson's own responses and writes them
back: the same bytes, every one (`probe/aeson/`: docxty's Haskell backend's
answers on made-up patients, control characters among them; mugen-app's
`server/test/compare.sh` too).

**Laws** (`PROPOSED.bend`, proved in `PROOF.bend`, `--verdict` too):
`run_append`, the reader is a fold over the text (reading two pieces one
after the other is reading them joined), so a text read piece by piece as it
comes reads as the whole; `show_spec`, `js.show` (the loop) writes what
`js.show.spec` writes, for every value (through `w_items`: what the loop
writes, reversed onto the rest, is what js.items writes before it; each
piece's writer puts its text before the rest, the `dist_` lemmas; a
string's characters and a lead's key likewise). Mutants (`./mutants.sh`,
each caught): end-of-text-forgets, show-loop-drops-commas,
show-loop-loses-a-quote, show-loop-keys-not-moved,
show-loop-escapes-reversed.

Not yet (wanted: `js.parse(js.show(j)) == Some j`, and
`js.from(s, Some(js.to(s, v))) == Some v`).
## This repository

Written for mugen-app (mugen's chat in a browser) as part of its Bend
backend, which replaced a Haskell one: a mention above of `backend/`,
`server/` or `server/test/compare.sh` is that app's. The libraries written
with it: [bend-wire](https://github.com/hhefesto/bend-wire), [bend-route](https://github.com/hhefesto/bend-route), [bend-files](https://github.com/hhefesto/bend-files), [bend-md](https://github.com/hhefesto/bend-md), [bend-sha2](https://github.com/hhefesto/bend-sha2), [bend-radix](https://github.com/hhefesto/bend-radix), [bend-text](https://github.com/hhefesto/bend-text), [bend-time](https://github.com/hhefesto/bend-time), [bend-entropy](https://github.com/hhefesto/bend-entropy), [bend-bcrypt](https://github.com/hhefesto/bend-bcrypt), [bend-bucket](https://github.com/hhefesto/bend-bucket).

**Using it.** Bend imports by path: clone this repository as `bend-json/`
beside your code,
and import it: `import ../bend-json/Json.bend as X`. In a Nix build, copy the flake's
source (or its `packages.default`) there.

**Checks** (`nix flake check`, with the pinned Bend 2.0.39):
`bend PROOF.bend --verdict` (its laws, rechecked by the BendTT kernel);
`./mutants.sh` (each mistake in `probe/mutants/` caught by the laws);
`probe/Words.bend` (aeson's words), `probe/Aeson.bend` (aeson's bytes),
`probe/Double.bend` (GHC's Double, by Bend and in node),
`probe/show.mjs` (the loop against the spec, in node; `probe/show-browser.sh`,
by hand, in WebKit and Chromium);
`bend FILE.bend --check-only` on each module.

**License**: MIT (`LICENSE`).

## From the Bend hub

Published as `hhefesto-json@1.2.0.0` (`0xaaff7ef5f741290c822450f5829db348`, 2026-12-26, public and permanent, MIT), the package
`nix build .#hub` makes (`checks.hub` checks it alone, under --verdict):

```python
import hhefesto-json@1.2.0.0/Json.bend as M
```

Every module is in it at the path it has here (`hub/Package.bend`, its
entry, imports them all), but Shape.bend: it imports bend-time's Time.bend, so take it from here. Version 1.1.0.0 (`0x17ed6969a461f3beadf325142f2bea6b`) has no Doc.bend; 1.0.0.0 (2026-11-22) has the recursive js.show, which runs out of a browser's stack on long lists; 1.0.1.0 (2026-12-09, `0xaa36bbc48a440f5ebd1a4307cfaa4bd5`) no Aeson.bend, Int.bend or Double.bend. Fetched from the hub into an empty
`BEND_LIB`, it checks and runs under Bend 2.0.39 (2026-12-11; 1.2.0.0's Doc.bend under 2.0.40 on 2026-12-26; 1.0.1.0 under 2.0.39 and 2.0.40 on 2026-12-09).
To publish a new version, in a writable copy of `nix build .#hub`:
`bend Package.bend --publish hhefesto-json@VERSION` (after `bend login`).
