import Base
import ../Doc.bend as D

# A file read and written back as Save writes it (CRLF, a final CRLF), or
# where it stops being JSON. For probe/doc-cmp.mjs:
#
#   bend probe/DocRt.bend -o rt.mjs
#   node probe/doc-cmp.mjs rt.mjs json_editor_save_test.cjs FILE...

def out(r: D.jd.Read) -> String:
  match r:
    case D.jd.Ok{n}:
      D.jd.save("\r\n", n)
    case D.jd.Bad{D.jd.Error{+o, +l, +c, w}}:
      "error " ++ Nat.show(o) ++ " " ++ Nat.show(l) ++ ":" ++ Nat.show(c) ++ " " ++ w

def roundtrip(+s: String) -> String:
  out(D.jd.parse(s))

def main() -> String:
  roundtrip("{\"a\": [1.50, -2e+3]}")
