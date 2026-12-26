import Base
import ../Doc.bend as D

# Doc.bend's cases, each worked by hand from aanalyzer-frontend-reflex's
# JsonDoc.hs (675129b0): parseJson, nodeToText, saveText, escapeJson,
# nodeAt, deleteAt, the errors' offset, line and column.
#
# Run: bend probe/Doc.bend

def check(+name: String, +got: String, +want: String) -> String:
  Bool.pick(String, String.eq(got, want), "ok   " ++ name ++ "\n", "FAIL " ++ name ++ ": got [" ++ got ++ "], want [" ++ want ++ "]\n")

def shown(r: D.jd.Read) -> String:
  match r:
    case D.jd.Ok{n}:
      D.jd.text("\n", n)
    case D.jd.Bad{D.jd.Error{+o, +l, +c, w}}:
      "error " ++ Nat.show(o) ++ " " ++ Nat.show(l) ++ ":" ++ Nat.show(c) ++ " " ++ w

def rt(+s: String) -> String:
  shown(D.jd.parse(s))

def c01() -> String:
  check("numbers as written, members in order, a duplicate key",
    rt("{\"a\": 1.928e+06, \"b\": [1385.0, true, null, -0.5E-3], \"a\": \"x\"}"),
    "{\n  \"a\": 1.928e+06,\n  \"b\": [\n    1385.0,\n    true,\n    null,\n    -0.5E-3\n  ],\n  \"a\": \"x\"\n}")

def c02() -> String:
  check("empty containers on one line", rt(" {\"e\" : {} , \"f\":[ ]}\r\n"), "{\n  \"e\": {},\n  \"f\": []\n}")

def c03() -> String:
  check("a scalar root", rt("  12 "), "12")

def c04() -> String:
  check("escapes read and written back", rt("[\"q\\\"b\\\\s\\/n\\nt\\tu\\u0001\\b\\f\\r\"]"), "[\n  \"q\\\"b\\\\s/n\\nt\\tu\\u0001\\b\\f\\r\"\n]")

def c05() -> String:
  check("a \\u pair joined, accents as themselves", rt("\"\\ud83d\\ude00 \\u00e9\\u00C5\""), "\"" ++ SCon{Chr{128512}, SCon{Chr{32}, SCon{Chr{233}, SCon{Chr{197}, SNil{}}}}} ++ "\"")

def c06() -> String:
  check("a lone surrogate is U+FFFD", rt("\"\\ud800x\\udc00\""), "\"" ++ SCon{Chr{65533}, SCon{Chr{120}, SCon{Chr{65533}, SNil{}}}} ++ "\"")

def c07() -> String:
  check("no colon", rt("{\"a\" 1}"), "error 5 1:6 expected ':'")

def c08() -> String:
  check("a trailing comma, line and column", rt("[1,\n 2,]"), "error 7 2:4 unexpected character")

def c09() -> String:
  check("a leading zero", rt("01"), "error 1 1:2 text after the end of the document")

def c10() -> String:
  check("a point with no digit", rt("1."), "error 2 1:3 expected a digit after the point")

def c11() -> String:
  check("an exponent with no digit", rt("1e+"), "error 2 1:3 expected a digit in the exponent")

def c12() -> String:
  check("a minus alone", rt("-"), "error 1 1:2 expected a digit")

def c13() -> String:
  check("a bad escape, at the backslash", rt("\"a\\q\""), "error 2 1:3 bad escape in a string")

def c14() -> String:
  check("a control character in a string", rt("\"a" ++ SCon{Chr{9}, SNil{}} ++ "b\""), "error 2 1:3 control character in a string")

def c15() -> String:
  check("a byte order mark", rt(SCon{Chr{65279}, SNil{}} ++ "{}"), "error 0 1:1 unexpected character")

def c16() -> String:
  check("unterminated string", rt("[\"ab"), "error 4 1:5 unterminated string")

def c17() -> String:
  check("the end of the text", rt("{\"a\":"), "error 5 1:6 unexpected end of the text")

def c18() -> String:
  check("expected a key", rt("{1:2}"), "error 1 1:2 expected a key")

def c19() -> String:
  check("expected , or }", rt("{\"a\":1 \"b\":2}"), "error 7 1:8 expected ',' or '}'")

def c20() -> String:
  check("a bad \\u", rt("\"\\u12g4\""), "error 3 1:4 bad \\u escape")

def node.of(r: D.jd.Read) -> D.jd.Node:
  match r:
    case D.jd.Ok{n}:
      n
    case D.jd.Bad{e}:
      D.jd.Node{"", False{}, D.jd.Null{}}

def doc() -> D.jd.Node:
  node.of(D.jd.parse("{\"a\": [10, 20, 30], \"b\": {\"c\": null}}"))

def set.x(+n: D.jd.Node) -> Maybe<&2, D.jd.Node>:
  Some{D.jd.Node{D.jd.name(n), D.jd.named(n), D.jd.Str{"x"}}}

def at.text(m: Maybe<&2, D.jd.Node>) -> String:
  match m:
    case None{}:
      "none"
    case Some{n}:
      D.jd.text("\n", n)

def c21() -> String:
  check("the node at [0, 2]", at.text(D.jd.at([0n, 2n], doc())), "30")

def c22() -> String:
  check("no node at [0, 3]", at.text(D.jd.at([0n, 3n], doc())), "none")

def c23() -> String:
  check("delete [0, 1]: the siblings move up", at.text(D.jd.delete([0n, 1n], doc())), "{\n  \"a\": [\n    10,\n    30\n  ],\n  \"b\": {\n    \"c\": null\n  }\n}")

def c24() -> String:
  check("the root cannot go", at.text(D.jd.delete([], doc())), "none")

def c25() -> String:
  check("Save: CRLF and a final one", D.jd.save("\r\n", D.jd.Node{"", False{}, D.jd.Arr{[D.jd.Node{"", False{}, D.jd.Num{""}}]}}), "[\r\n  0\r\n]\r\n")

def c26() -> String:
  check("set a value at [1, 0]", D.jd.text("\n", D.jd.modify([1n, 0n], n => set.x(n), doc())), "{\n  \"a\": [\n    10,\n    20,\n    30\n  ],\n  \"b\": {\n    \"c\": \"x\"\n  }\n}")

def main() -> String:
  c01() ++ c02() ++ c03() ++ c04() ++ c05() ++ c06() ++ c07() ++ c08() ++ c09() ++ c10() ++ c11() ++ c12() ++ c13() ++ c14() ++ c15() ++ c16() ++ c17() ++ c18() ++ c19() ++ c20() ++ c21() ++ c22() ++ c23() ++ c24() ++ c25() ++ c26()
