import Base
import ../Json.bend as J
import ../Codec.bend as C

# Codec's aeson's words (js.ae.*) on bodies, each as the Haskell backend
# (servant, aeson 2) answered it, 12-08 (probe/words.expected, a line
# each). `bend probe/Words.bend` prints the lines; the flake compares them.

def pw.r(r: Result<&2, &2, String, J.js.Json>) -> String:
  match r:
    case Fail{e}:
      e
    case Done{j}:
      "ok " ++ J.js.show(j)

def pw.t(r: Result<&2, &2, String, String>) -> String:
  match r:
    case Fail{e}:
      e
    case Done{s}:
      "ok " ++ s

def pw.m(r: Result<&2, &2, String, Maybe<&2, String>>) -> String:
  match r:
    case Fail{e}:
      e
    case Done{None{}}:
      "ok none"
    case Done{Some{s}}:
      "ok " ++ s

def pw.o(+s: String) -> J.js.Json:
  Maybe.default(&2, J.js.Json, J.js.parse(s), J.js.Null{})

def main() -> IO(Unit):
  IO.print(String.join([
    pw.r(C.js.ae.read("")),
    pw.r(C.js.ae.read("   ")),
    pw.r(C.js.ae.read("\n")),
    pw.r(C.js.ae.read("garbage")),
    pw.r(C.js.ae.read("garbage stuff")),
    pw.r(C.js.ae.read("  garbage")),
    pw.r(C.js.ae.read("{\"a\":1} xyz abc")),
    pw.r(C.js.ae.read("{\"a\":1}   x")),
    pw.r(C.js.ae.read("{\"a\":1} x\ty\nz")),
    pw.r(C.js.ae.read("{\"a\":1} \"a b\"")),
    pw.r(C.js.ae.read("{\"a\":1}x")),
    pw.r(C.js.ae.read("true false")),
    pw.r(C.js.ae.read("{\"username\":\"x\",\"password\":\"y\"}}")),
    pw.r(C.js.ae.read("{\"a\":1} é x")),
    pw.r(C.js.ae.object("NoteReq", "[1]")),
    pw.r(C.js.ae.object("NoteReq", "\"x\"")),
    pw.r(C.js.ae.object("NoteReq", "5")),
    pw.r(C.js.ae.object("NoteReq", "null")),
    pw.r(C.js.ae.object("NoteReq", "true")),
    pw.r(C.js.ae.object("NoteReq", " {\"content\": \"a\"} ")),
    pw.t(C.js.ae.field(pw.o("{\"x\":1}"), "content")),
    pw.t(C.js.ae.field(pw.o("{\"content\":5}"), "content")),
    pw.t(C.js.ae.field(pw.o("{\"content\":null}"), "content")),
    pw.t(C.js.ae.field(pw.o("{\"content\":[\"a\"]}"), "content")),
    pw.t(C.js.ae.field(pw.o("{\"content\":{}}"), "content")),
    pw.t(C.js.ae.field(pw.o("{\"content\":true}"), "content")),
    pw.t(C.js.ae.field(pw.o("{\"username\":null,\"password\":\"y\"}"), "username")),
    pw.m(C.js.ae.field.may(pw.o("{\"historia_fecha\":5}"), "historia_fecha")),
    pw.m(C.js.ae.field.may(pw.o("{\"dob\":5}"), "dob")),
    pw.m(C.js.ae.field.may(pw.o("{\"dob\":null}"), "dob")),
    pw.m(C.js.ae.field.may(pw.o("{}"), "dob")),
    pw.m(C.js.ae.field.may(pw.o("{\"dob\":\"1/2\"}"), "dob"))], "\n"))
