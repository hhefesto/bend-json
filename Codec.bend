import Base
import ./Json.bend as J

# Codec: typed JSON, aeson's ToJSON and FromJSON as the Haskell backend's
# generic instances have them, as functions of a shape.
#
# A shape describes a type: `js.Val(s)` is the type it describes (as
# servant's and aeson's type classes are functions of a type, here the type
# is a function of a value). `js.to(s, v)` is v's JSON, `js.from(s, j)` reads
# a value of the type back. A record is its fields, each a name and a shape,
# in the order aeson writes them (by name); `Maybe` is null or the value
# (missing reads as None); a pair is a two-element array; a sum of two
# constructors is aeson's tagged object, {"contents": .., "tag": name}.
#
# Every def is prefixed `js.` (a program's defs share one namespace).

# two values, a Data pair (Bend's `&` pairs are Types)
type js.P<-A: Data, -B: Data> is Data:
  js.P{a: A, b: B}

type js.Sh is Data:
  js.SBool{}
  js.SNat{}
  js.SNum{}
  js.SText{}
  js.SAny{}
  js.SList{t: js.Sh}
  js.SMaybe{t: js.Sh}
  js.SPair{a: js.Sh, b: js.Sh}
  js.SField{k: String, t: js.Sh, rest: js.Sh}
  js.SEnd{}
  js.SSum{c1: String, a: js.Sh, c2: String, b: js.Sh}

# The type a shape describes
def js.Val(s: js.Sh) -> Data:
  match s:
    case js.SBool{}:
      Bool
    case js.SNat{}:
      Nat
    case js.SNum{}:
      J.js.Num
    case js.SText{}:
      String
    case js.SAny{}:
      J.js.Json
    case js.SList{t}:
      List<&2, js.Val(t)>
    case js.SMaybe{t}:
      Maybe<&2, js.Val(t)>
    case js.SPair{a, b}:
      js.P<js.Val(a), js.Val(b)>
    case js.SField{k, t, r}:
      js.P<js.Val(t), js.Val(r)>
    case js.SEnd{}:
      Unit
    case js.SSum{c1, a, c2, b}:
      Either<&2, &2, js.Val(a), js.Val(b)>

# a field before the object of the rest
def js.field(+k: String, v: J.js.Json, o: J.js.Json) -> J.js.Json:
  match o:
    case J.js.Obj{ks, vs}:
      J.js.Obj{k <> ks, v <> vs}
    case x:
      J.js.Obj{[k], [v]}

# a value before the array of the rest
def js.cons(x: J.js.Json, a: J.js.Json) -> J.js.Json:
  match a:
    case J.js.Arr{xs}:
      J.js.Arr{x <> xs}
    case y:
      J.js.Arr{[x]}

# A value's JSON
def js.to(+s: js.Sh, v: js.Val(s)) -> J.js.Json:
  match s v:
    case js.SBool{} b:
      J.js.Bool{b}
    case js.SNat{} n:
      J.js.nat(n)
    case js.SNum{} n:
      J.js.Number{n}
    case js.SText{} t:
      J.js.Str{t}
    case js.SAny{} j:
      j
    case js.SList{+t} Nil{}:
      J.js.Arr{[]}
    case js.SList{+t} Con{x, xs}:
      js.cons(js.to(t, x), js.to(js.SList{t}, xs))
    case js.SMaybe{+t} None{}:
      J.js.Null{}
    case js.SMaybe{+t} Some{x}:
      js.to(t, x)
    case js.SPair{+a, +b} js.P{x, y}:
      J.js.Arr{[js.to(a, x), js.to(b, y)]}
    case js.SField{+k, +t, +r} js.P{x, y}:
      js.field(k, js.to(t, x), js.to(r, y))
    case js.SEnd{} u:
      J.js.Obj{[], []}
    case js.SSum{+c1, +a, +c2, +b} Inl{x}:
      J.js.Obj{["contents", "tag"], [js.to(a, x), J.js.Str{c1}]}
    case js.SSum{+c1, +a, +c2, +b} Inr{y}:
      J.js.Obj{["contents", "tag"], [js.to(b, y), J.js.Str{c2}]}

# Reading
# -------

def js.get.m(m: Maybe<&2, J.js.Json>, +k: String) -> Maybe<&2, J.js.Json>:
  match m:
    case Some{j}:
      J.js.get(j, k)
    case None{}:
      None{}

def js.from.cons(-A: Data, x: Maybe<&2, A>, xs: Maybe<&2, List<&2, A>>) -> Maybe<&2, List<&2, A>>:
  match x xs:
    case Some{y} Some{ys}:
      Some{y <> ys}
    case a b:
      None{}

def js.from.pair(-A: Data, -B: Data, x: Maybe<&2, A>, y: Maybe<&2, B>) -> Maybe<&2, js.P<A, B>>:
  match x y:
    case Some{a} Some{b}:
      Some{js.P{a, b}}
    case a b:
      None{}

def js.from.some(-A: Data, x: Maybe<&2, A>) -> Maybe<&2, Maybe<&2, A>>:
  match x:
    case Some{a}:
      Some{Some{a}}
    case None{}:
      None{}

def js.from.inl(-A: Data, -B: Data, x: Maybe<&2, A>) -> Maybe<&2, Either<&2, &2, A, B>>:
  match x:
    case Some{a}:
      Some{Inl{a}}
    case None{}:
      None{}

def js.from.inr(-A: Data, -B: Data, x: Maybe<&2, B>) -> Maybe<&2, Either<&2, &2, A, B>>:
  match x:
    case Some{b}:
      Some{Inr{b}}
    case None{}:
      None{}

def js.from.sum(one: Bool, two: Bool, -A: Data, -B: Data, x: Maybe<&2, A>, y: Maybe<&2, B>) -> Maybe<&2, Either<&2, &2, A, B>>:
  match one two:
    case True{} _:
      js.from.inl(A, B, x)
    case False{} True{}:
      js.from.inr(A, B, y)
    case False{} False{}:
      None{}

def js.tag(m: Maybe<&2, J.js.Json>) -> String:
  match m:
    case Some{J.js.Str{s}}:
      s
    case x:
      ""

# A value read back from JSON that may be missing (an object's field)
def js.from(+s: js.Sh, +m: Maybe<&2, J.js.Json>) -> Maybe<&2, js.Val(s)>:
  match s m:
    case js.SBool{} Some{J.js.Bool{b}}:
      Some{b}
    case js.SNat{} Some{J.js.Number{n}}:
      J.js.n.whole(n)
    case js.SNum{} Some{J.js.Number{n}}:
      Some{n}
    case js.SText{} Some{J.js.Str{t}}:
      Some{t}
    case js.SAny{} Some{j}:
      Some{j}
    case js.SList{+t} Some{J.js.Arr{Nil{}}}:
      Some{[]}
    case js.SList{+t} Some{J.js.Arr{Con{x, xs}}}:
      js.from.cons(js.Val(t), js.from(t, Some{x}), js.from(js.SList{t}, Some{J.js.Arr{xs}}))
    case js.SMaybe{+t} None{}:
      Some{None{}}
    case js.SMaybe{+t} Some{J.js.Null{}}:
      Some{None{}}
    case js.SMaybe{+t} Some{j}:
      js.from.some(js.Val(t), js.from(t, Some{j}))
    case js.SPair{+a, +b} Some{J.js.Arr{Con{x, Con{y, Nil{}}}}}:
      js.from.pair(js.Val(a), js.Val(b), js.from(a, Some{x}), js.from(b, Some{y}))
    case js.SField{+k, +t, +r} o:
      js.from.pair(js.Val(t), js.Val(r), js.from(t, js.get.m(o, k)), js.from(r, o))
    case js.SEnd{} Some{J.js.Obj{ks, vs}}:
      Some{Unit{}}
    case js.SSum{+c1, +a, +c2, +b} o:
      js.from.sum(String.eq(js.tag(js.get.m(o, "tag")), c1), String.eq(js.tag(js.get.m(o, "tag")), c2),
        js.Val(a), js.Val(b), js.from(a, js.get.m(o, "contents")), js.from(b, js.get.m(o, "contents")))
    case x y:
      None{}

# text read as a value of a shape
def js.decode(+s: js.Sh, t: String) -> Maybe<&2, js.Val(s)>:
  js.from(s, J.js.parse(t))

def js.encode(+s: js.Sh, v: js.Val(s)) -> String:
  J.js.show(js.to(s, v))

# Aeson's words
# -------------
#
# What aeson says when a body is not the JSON its reader wants, as servant
# answers it (400, the text as it is): for readers written with withObject,
# .: and .:? on Text fields (docxty's and the other Haskell backends'
# FromJSON instances). Exact, as aeson 2's: blank text ("not enough
# input"); a value with more after it ("endOfInput at" the rest as aeson
# shows it: to the line's end, without spaces, tabs, returns or quotes);
# text not JSON from its first character ("Failed reading: not a valid json
# value at", shown so); a value that is not an object; a key missing; a
# field that is not text (at aeson's path to it: $.key, or $['key'] for a
# key that is not an identifier). Malformed JSON further in is told as the
# third kind, or, when the text ends inside its value, as "not enough
# input": aeson adds what it expected there, which is not said here.

def js.ae.kind(j: J.js.Json) -> String:
  match j:
    case J.js.Null{}:
      "Null"
    case J.js.Bool{b}:
      "Boolean"
    case J.js.Number{n}:
      "Number"
    case J.js.Str{s}:
      "String"
    case J.js.Arr{xs}:
      "Array"
    case J.js.Obj{ks, vs}:
      "Object"

# JSON's white space
def js.ae.ws(+c: U32) -> Bool:
  U32.is_eq(c, 32) || (U32.is_eq(c, 9) || (U32.is_eq(c, 10) || U32.is_eq(c, 13)))

def js.ae.blank(s: String) -> Bool:
  match s:
    case SNil{}:
      True{}
    case SCon{Chr{+c}, t}:
      js.ae.ws(c) && js.ae.blank(t)

def js.ae.keep(+c: U32, +acc: String) -> String:
  Bool.pick(String, U32.is_eq(c, 32) || (U32.is_eq(c, 9) || (U32.is_eq(c, 13) || U32.is_eq(c, 34))), acc, SCon{Chr{c}, acc})

def js.ae.shown.at(nl: Bool, +c: U32, acc: String, more: String -> String) -> String:
  match nl:
    case True{}:
      J.js.rev.onto(acc, "")
    case False{}:
      more(js.ae.keep(c, acc))

def js.ae.shown.go(s: String, acc: String) -> String:
  match s:
    case SNil{}:
      J.js.rev.onto(acc, "")
    case SCon{Chr{+c}, t}:
      js.ae.shown.at(U32.is_eq(c, 10), c, acc, a => js.ae.shown.go(t, a))

# the rest of a text as aeson shows it in a refusal: to the line's end,
# without spaces, tabs, returns or quotes (a loop)
def js.ae.shown(s: String) -> String:
  js.ae.shown.go(s, "")

def js.ae.done(st: J.js.St) -> Bool:
  Maybe.is_some(&2, J.js.Json, J.js.fin(st))

def js.ae.is.bad(+st: J.js.St) -> Bool:
  match st:
    case J.js.St{x, J.js.MBad{}}:
      True{}
    case y:
      False{}

def js.ae.why.at(bad: Bool, before: Bool, +c: U32, t: String, +st: J.js.St, +all: String, more: Unit -> String) -> String:
  match bad before:
    case True{} True{}:
      "Error in $: endOfInput at '" ++ js.ae.shown(SCon{Chr{c}, t}) ++ "'"
    case True{} False{}:
      "Error in $: Failed reading: not a valid json value at '" ++ js.ae.shown(all) ++ "'"
    case False{} x:
      more(Unit{})

# why text that is not blank does not read as JSON: the reader run a
# character at a time to where it fails (a loop)
def js.ae.why.go(s: String, +st: J.js.St, +all: String) -> String:
  match s:
    case SNil{}:
      "Error in $: not enough input"
    case SCon{Chr{+c}, +t}:
      js.ae.why.at(js.ae.is.bad(J.js.step(st, c)), js.ae.done(st), c, t, st, all, u => js.ae.why.go(t, J.js.step(st, c), all))

def js.ae.parsed(m: Maybe<&2, J.js.Json>, +s: String) -> Result<&2, &2, String, J.js.Json>:
  match m:
    case Some{j}:
      Done{j}
    case None{}:
      Fail{js.ae.why.go(s, J.js.St{[], J.js.MVal{}}, s)}

def js.ae.read.at(blank: Bool, +s: String) -> Result<&2, &2, String, J.js.Json>:
  match blank:
    case True{}:
      Fail{"Error in $: not enough input"}
    case False{}:
      js.ae.parsed(J.js.parse(s), s)

# a body read as JSON, or aeson's words for why not
def js.ae.read(+s: String) -> Result<&2, &2, String, J.js.Json>:
  js.ae.read.at(js.ae.blank(s), s)

def js.ae.object.of(+name: String, j: J.js.Json) -> Result<&2, &2, String, J.js.Json>:
  match j:
    case J.js.Obj{ks, vs}:
      Done{J.js.Obj{ks, vs}}
    case x:
      Fail{"Error in $: parsing " ++ name ++ " failed, expected Object, but encountered " ++ js.ae.kind(x)}

def js.ae.object.r(+name: String, r: Result<&2, &2, String, J.js.Json>) -> Result<&2, &2, String, J.js.Json>:
  match r:
    case Fail{e}:
      Fail{e}
    case Done{j}:
      js.ae.object.of(name, j)

# a body read as an object (withObject NAME), or why not
def js.ae.object(+name: String, +s: String) -> Result<&2, &2, String, J.js.Json>:
  js.ae.object.r(name, js.ae.read(s))

def js.ae.alnum.go(s: String, ok: Bool) -> Bool:
  match s:
    case SNil{}:
      ok
    case SCon{+h, t}:
      js.ae.alnum.go(t, ok && (Char.is_alpha(h) || Char.is_digit(h)))

# an identifier, as aeson's paths have one: a letter, then letters and digits
def js.ae.ident(s: String) -> Bool:
  match s:
    case SNil{}:
      False{}
    case SCon{+h, t}:
      Char.is_alpha(h) && js.ae.alnum.go(t, True{})

def js.ae.esc.key(s: String) -> String:
  match s:
    case SNil{}:
      ""
    case SCon{Chr{+c}, t}:
      Bool.pick(String, U32.is_eq(c, 39) || U32.is_eq(c, 92), "\\", "") ++ SCon{Chr{c}, js.ae.esc.key(t)}

# aeson's path to a key: ".k" when k is an identifier, else "['k']" (its '
# and \ escaped)
def js.ae.path(+k: String) -> String:
  Bool.pick(String, js.ae.ident(k), "." ++ k, "['" ++ js.ae.esc.key(k) ++ "']")

# a field's value as Text, or why not
def js.ae.text(+k: String, j: J.js.Json) -> Result<&2, &2, String, String>:
  match j:
    case J.js.Str{s}:
      Done{s}
    case x:
      Fail{"Error in $" ++ js.ae.path(k) ++ ": parsing Text failed, expected String, but encountered " ++ js.ae.kind(x)}

def js.ae.field.of(m: Maybe<&2, J.js.Json>, +k: String) -> Result<&2, &2, String, String>:
  match m:
    case None{}:
      Fail{"Error in $: key \"" ++ k ++ "\" not found"}
    case Some{j}:
      js.ae.text(k, j)

# o .: k, a Text
def js.ae.field(+o: J.js.Json, +k: String) -> Result<&2, &2, String, String>:
  js.ae.field.of(J.js.get(o, k), k)

def js.ae.some(r: Result<&2, &2, String, String>) -> Result<&2, &2, String, Maybe<&2, String>>:
  match r:
    case Fail{e}:
      Fail{e}
    case Done{s}:
      Done{Some{s}}

def js.ae.may.of(m: Maybe<&2, J.js.Json>, +k: String) -> Result<&2, &2, String, Maybe<&2, String>>:
  match m:
    case None{}:
      Done{None{}}
    case Some{J.js.Null{}}:
      Done{None{}}
    case Some{j}:
      js.ae.some(js.ae.text(k, j))

# o .:? k, a Maybe Text (missing or null: Nothing)
def js.ae.field.may(+o: J.js.Json, +k: String) -> Result<&2, &2, String, Maybe<&2, String>>:
  js.ae.may.of(J.js.get(o, k), k)

# whether o has the key k (KeyMap.member)
def js.ae.has(+o: J.js.Json, +k: String) -> Bool:
  Maybe.is_some(&2, J.js.Json, J.js.get(o, k))

def js.ae.mays.next(r: Result<&2, &2, String, Maybe<&2, String>>, more: List<&2, Maybe<&2, String>> -> Result<&2, &2, String, List<&2, Maybe<&2, String>>>, acc: List<&2, Maybe<&2, String>>) -> Result<&2, &2, String, List<&2, Maybe<&2, String>>>:
  match r:
    case Fail{e}:
      Fail{e}
    case Done{m}:
      more(m <> acc)

def js.ae.mays.go(+o: J.js.Json, ks: List<&2, String>, acc: List<&2, Maybe<&2, String>>) -> Result<&2, &2, String, List<&2, Maybe<&2, String>>>:
  match ks:
    case Nil{}:
      Done{List.reverse(&2, Maybe<&2, String>, acc)}
    case Con{+k, t}:
      js.ae.mays.next(js.ae.field.may(o, k), a => js.ae.mays.go(o, t, a), acc)

# o .:? k for each k, read in order: the first refusal is the one told
def js.ae.fields.may(+o: J.js.Json, ks: List<&2, String>) -> Result<&2, &2, String, List<&2, Maybe<&2, String>>>:
  js.ae.mays.go(o, ks, [])
