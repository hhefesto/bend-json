import Base
import ./Aeson.bend as A
import ./Json.bend as J
import ./Int.bend as I
import ../bend-time/Time.bend as T

# Shape: a request body's type as a value, and the body read by it as the
# Haskell backend reads it (aeson's Generic FromJSON with defaultOptions,
# Aeson.bend), its failure in aeson's words (servant's 400).
#
# What it means. A shape (`sh.T`) denotes a partial function from JSON
# values to JSON values, the value normalized: a record keeps its declared
# fields only, in the order declared, a Maybe field that is missing is
# null, an integer is written as its digits. `sh.read(t, bytes)` is that
# function on a body's bytes, or why it is undefined there:
#
#   a record      an object; its fields are read in the order declared, the
#                 first that does not read saying why; a field that is not
#                 a Maybe must be there ("key ... not found"); other keys
#                 are ignored
#   a Maybe       null, or what its shape reads
#   a list        an array, each element at its index
#   an enum       one of its constructors' names (a sum of nullary
#                 constructors: aeson writes each as its name)
#   a sum         an object whose "tag" names one of its constructors and
#                 whose "contents" is the constructor's field (constructors
#                 of no field, `sh.No{}`, or of one: aeson's TaggedObject)
#   a UTCTime     a string text-iso8601 reads as one (bend-time), written
#                 back in one form, with its offset
#   Text, Bool, Int, Int64, any value
#   a Double      a number, null (NaN) or the text "-inf" or "+inf"
#
# A handler gives the normalized value to PostgreSQL as one argument (its
# text, `sh.show`), so what a query reads of a body is what the shape let
# through: a field's type is checked once, here.
#
# The walk is one def (`sh.go`): a record's fields and a list's elements
# are read by the same function that reads a value, so it takes what to do
# next as a value (`sh.M`) and counts down a fuel (Bend has no mutual
# recursion; the fuel bounds the steps: a body of n bytes takes fewer than
# 2n + 2).
#
# Every def is prefixed `sh.` (a program's defs share one namespace).

type sh.T is Data:
  sh.Text{}
  sh.Int{}
  sh.I64{}
  sh.Bool{}
  sh.Dbl{}
  sh.Any{}
  sh.Time{}
  sh.May{t: sh.T}
  sh.Arr{t: sh.T}
  sh.Enum{name: String, tags: List<&2, String>}
  sh.Rec{name: String, fs: List<&2, sh.F>}
  sh.Sum{name: String, alts: List<&2, sh.F>}
  sh.No{}

type sh.F is Data:
  sh.F{key: String, t: sh.T}

type sh.M is Data:
  sh.One{t: sh.T, j: J.js.Json}
  sh.Fs{name: String, fs: List<&2, sh.F>, ks: List<&2, String>, vs: List<&2, J.js.Json>}
  sh.Xs{t: sh.T, xs: List<&2, J.js.Json>, i: Nat}

def sh.R() -> Data:
  Result<&2, &2, A.ae.Err, J.js.Json>

def sh.text(j: J.js.Json) -> sh.R():
  match j:
    case J.js.Str{s}:
      Done{J.js.Str{s}}
    case x:
      A.ae.ctx(J.js.Json, "Text", A.ae.mismatch(J.js.Json, "String", x))

def sh.bool(j: J.js.Json) -> sh.R():
  match j:
    case J.js.Bool{b}:
      Done{J.js.Bool{b}}
    case x:
      A.ae.mismatch(J.js.Json, "Bool", x)

# a Double as aeson 2.2 reads one (parseRealFloat): a number; null, which
# it reads as NaN; the texts "-inf" and "+inf", its infinities. Each is
# kept as it came (the number, null, the text)
def sh.dbl.no(+t: String) -> sh.R():
  A.ae.ctx(J.js.Json, "Double", A.ae.no(J.js.Json, "unexpected " ++ t))

def sh.dbl.inf(+s: String) -> sh.R():
  Bool.pick(sh.R(), String.eq(s, "-inf") || String.eq(s, "+inf"), Done{J.js.Str{s}}, sh.dbl.no("String"))

def sh.dbl(j: J.js.Json) -> sh.R():
  match j:
    case J.js.Number{n}:
      Done{J.js.Number{n}}
    case J.js.Null{}:
      Done{J.js.Null{}}
    case J.js.Str{s}:
      sh.dbl.inf(s)
    case x:
      sh.dbl.no(A.ae.type.of(x))

def sh.int.got(r: Result<&2, &2, A.ae.Err, I.in.I>) -> sh.R():
  match r:
    case Fail{e}:
      Fail{e}
    case Done{i}:
      Done{I.in.json(i)}

def sh.tags.go(ts: List<&2, String>) -> List<&2, String>:
  match ts:
    case Nil{}:
      []
    case Con{t, rest}:
      A.ae.show.s(t) <> sh.tags.go(rest)

def sh.has(ts: List<&2, String>, +s: String) -> Bool:
  match ts:
    case Nil{}:
      False{}
    case Con{t, rest}:
      String.eq(t, s) || sh.has(rest, s)

def sh.enum.at(hit: Bool, +name: String, +tags: List<&2, String>, +s: String) -> sh.R():
  match hit:
    case True{}:
      Done{J.js.Str{s}}
    case False{}:
      A.ae.no(J.js.Json, "parsing " ++ name ++ " failed, expected one of the tags ["
        ++ String.join(sh.tags.go(tags), ",") ++ "], but found tag " ++ A.ae.show.s(s))

def sh.enum(+name: String, +tags: List<&2, String>, j: J.js.Json) -> sh.R():
  match j:
    case J.js.Str{+s}:
      sh.enum.at(sh.has(tags, s), name, tags, s)
    case x:
      A.ae.ctx(J.js.Json, name, A.ae.mismatch(J.js.Json, "String", x))

def sh.may(j: J.js.Json, k: J.js.Json -> sh.R()) -> sh.R():
  match j:
    case J.js.Null{}:
      Done{J.js.Null{}}
    case x:
      k(x)

def sh.arr(j: J.js.Json, k: List<&2, J.js.Json> -> sh.R()) -> sh.R():
  match j:
    case J.js.Arr{xs}:
      k(xs)
    case x:
      A.ae.ctx(J.js.Json, "[]", A.ae.mismatch(J.js.Json, "Array", x))

def sh.rec(+name: String, j: J.js.Json, k: List<&2, String> -> List<&2, J.js.Json> -> sh.R()) -> sh.R():
  match j:
    case J.js.Obj{ks, vs}:
      k(ks, vs)
    case x:
      A.ae.ctx(J.js.Json, name, A.ae.mismatch(J.js.Json, "Object", x))

# whether a field of this shape may be missing (a Maybe)
def sh.omits(t: sh.T) -> Bool:
  match t:
    case sh.May{x}:
      True{}
    case y:
      False{}

def sh.fld(m: Maybe<&2, J.js.Json>, omit: Bool, +name: String, +key: String, k: J.js.Json -> sh.R()) -> sh.R():
  match m omit:
    case Some{v} o:
      A.ae.at(J.js.Json, A.ae.K{key}, k(v))
    case None{} True{}:
      Done{J.js.Null{}}
    case None{} False{}:
      A.ae.no(J.js.Json, "parsing " ++ name ++ " failed, key " ++ A.ae.show.s(key) ++ " not found")

def sh.obj.cons(+key: String, v: J.js.Json, rest: sh.R()) -> sh.R():
  match rest:
    case Done{J.js.Obj{ks, vs}}:
      Done{J.js.Obj{key <> ks, v <> vs}}
    case Done{x}:
      Done{x}
    case Fail{e}:
      Fail{e}

def sh.arr.cons(v: J.js.Json, rest: sh.R()) -> sh.R():
  match rest:
    case Done{J.js.Arr{xs}}:
      Done{J.js.Arr{v <> xs}}
    case Done{x}:
      Done{x}
    case Fail{e}:
      Fail{e}

def sh.then(r: sh.R(), k: J.js.Json -> sh.R()) -> sh.R():
  match r:
    case Fail{e}:
      Fail{e}
    case Done{v}:
      k(v)


# a UTCTime (aeson 2.2: text-iso8601's parseUTCTime, bend-time's
# tm.zt.read): the time with its offset, written in one form
def sh.time.got(r: Result<&2, &2, String, T.tm.Zt>) -> sh.R():
  match r:
    case Done{z}:
      Done{J.js.Str{T.tm.zt.show(z)}}
    case Fail{m}:
      A.ae.no(J.js.Json, "could not parse date: " ++ m)

def sh.time(j: J.js.Json) -> sh.R():
  match j:
    case J.js.Str{s}:
      sh.time.got(T.tm.zt.read(s))
    case x:
      A.ae.ctx(J.js.Json, "UTCTime", A.ae.mismatch(J.js.Json, "String", x))

# A sum of constructors with no field or one (aeson's TaggedObject "tag"
# "contents"): an object whose "tag" names a constructor, and whose
# "contents" is the constructor's field (none for `sh.No{}`: other keys are
# ignored). An alternative is its tag and its field's shape.
def sh.alt(alts: List<&2, sh.F>, +s: String) -> Maybe<&2, sh.T>:
  match alts:
    case Nil{}:
      None{}
    case Con{sh.F{+key, +t}, rest}:
      Bool.pick(Maybe<&2, sh.T>, String.eq(key, s), Some{t}, sh.alt(rest, s))

def sh.alt.tags(alts: List<&2, sh.F>) -> List<&2, String>:
  match alts:
    case Nil{}:
      []
    case Con{sh.F{key, t}, rest}:
      A.ae.show.s(key) <> sh.alt.tags(rest)

def sh.sum.done(s: String, r: sh.R()) -> sh.R():
  match r:
    case Fail{e}:
      Fail{e}
    case Done{v}:
      Done{J.js.Obj{["tag", "contents"], [J.js.Str{s}, v]}}

def sh.sum.contents(m: Maybe<&2, J.js.Json>, name: String, +s: String, t: sh.T, k: sh.T -> J.js.Json -> sh.R()) -> sh.R():
  match m:
    case None{}:
      A.ae.no(J.js.Json, "parsing " ++ name ++ "(" ++ s ++ ") failed, key \"contents\" not found")
    case Some{v}:
      sh.sum.done(s, A.ae.at(J.js.Json, A.ae.K{"contents"}, k(t, v)))

def sh.sum.alt(m: Maybe<&2, sh.T>, name: String, alts: List<&2, sh.F>, +s: String, ks: List<&2, String>, vs: List<&2, J.js.Json>, k: sh.T -> J.js.Json -> sh.R()) -> sh.R():
  match m:
    case None{}:
      A.ae.at(J.js.Json, A.ae.K{"tag"}, A.ae.no(J.js.Json, "parsing " ++ name ++ " failed, expected tag field to be one of [" ++ String.join(sh.alt.tags(alts), ",") ++ "], but found tag " ++ A.ae.show.s(s)))
    case Some{sh.No{}}:
      Done{J.js.Obj{["tag"], [J.js.Str{s}]}}
    case Some{t}:
      sh.sum.contents(J.js.find(ks, vs, "contents"), name, s, t, k)

def sh.sum.tag(m: Maybe<&2, J.js.Json>, +name: String, +alts: List<&2, sh.F>, ks: List<&2, String>, vs: List<&2, J.js.Json>, k: sh.T -> J.js.Json -> sh.R()) -> sh.R():
  match m:
    case None{}:
      A.ae.no(J.js.Json, "parsing " ++ name ++ " failed, expected Object with key \"tag\" containing one of [" ++ String.join(sh.alt.tags(alts), ",") ++ "], key \"tag\" not found")
    case Some{J.js.Str{+s}}:
      sh.sum.alt(sh.alt(alts, s), name, alts, s, ks, vs, k)
    case Some{x}:
      A.ae.at(J.js.Json, A.ae.K{"tag"}, A.ae.no(J.js.Json, "parsing " ++ name ++ " failed, expected Object with key \"tag\" containing one of [" ++ String.join(sh.alt.tags(alts), ",") ++ "], parsing Text failed, expected String, but encountered " ++ A.ae.type.of(x)))

def sh.sum(+name: String, alts: List<&2, sh.F>, j: J.js.Json, k: sh.T -> J.js.Json -> sh.R()) -> sh.R():
  match j:
    case J.js.Obj{+ks, +vs}:
      sh.sum.tag(J.js.find(ks, vs, "tag"), name, alts, ks, vs, k)
    case x:
      A.ae.ctx(J.js.Json, name, A.ae.mismatch(J.js.Json, "Object", x))
def sh.go(+fuel: Nat, m: sh.M) -> sh.R():
  match fuel m:
    case 0n x:
      A.ae.no(J.js.Json, "the value is nested too deep")
    case 1n+p sh.One{sh.Text{}, j}:
      sh.text(j)
    case 1n+p sh.One{sh.Int{}, j}:
      sh.int.got(A.ae.i(j))
    case 1n+p sh.One{sh.I64{}, j}:
      sh.int.got(A.ae.i64(j))
    case 1n+p sh.One{sh.Bool{}, j}:
      sh.bool(j)
    case 1n+p sh.One{sh.Dbl{}, j}:
      sh.dbl(j)
    case 1n+p sh.One{sh.Time{}, j}:
      sh.time(j)
    case 1n+p sh.One{sh.Any{}, j}:
      Done{j}
    case 1n+p sh.One{sh.Enum{+name, +tags}, j}:
      sh.enum(name, tags, j)
    case 1n+p sh.One{sh.May{t}, j}:
      sh.may(j, x => sh.go(p, sh.One{t, x}))
    case 1n+p sh.One{sh.Arr{t}, j}:
      sh.arr(j, xs => sh.go(p, sh.Xs{t, xs, 0n}))
    case 1n+p sh.One{sh.Rec{+name, fs}, j}:
      sh.rec(name, j, ks => vs => sh.go(p, sh.Fs{name, fs, ks, vs}))
    case 1n+p sh.One{sh.No{}, j}:
      Done{J.js.Null{}}
    case 1n+p sh.One{sh.Sum{+name, alts}, j}:
      sh.sum(name, alts, j, t => x => sh.go(p, sh.One{t, x}))
    case 1n+p sh.Fs{name, Nil{}, ks, vs}:
      Done{J.js.Obj{[], []}}
    case 1n+p sh.Fs{+name, Con{sh.F{+key, +t}, rest}, +ks, +vs}:
      sh.then(sh.fld(J.js.find(ks, vs, key), sh.omits(t), name, key, v => sh.go(p, sh.One{t, v})),
        v => sh.obj.cons(key, v, sh.go(p, sh.Fs{name, rest, ks, vs})))
    case 1n+p sh.Xs{t, Nil{}, i}:
      Done{J.js.Arr{[]}}
    case 1n+p sh.Xs{+t, Con{x, rest}, +i}:
      sh.then(A.ae.at(J.js.Json, A.ae.Ix{i}, sh.go(p, sh.One{t, x})),
        v => sh.arr.cons(v, sh.go(p, sh.Xs{t, rest, 1n+i})))

def sh.read.got(+t: sh.T, +fuel: Nat, r: Result<&2, &2, String, A.ae.Tk>) -> Result<&2, &2, String, J.js.Json>:
  match r:
    case Fail{m}:
      Fail{m}
    case Done{A.ae.Tk{v, rest}}:
      A.ae.fin(J.js.Json, sh.go(fuel, sh.One{t, v}), A.ae.spaces(rest))

# a body's bytes read by the shape: the normalized value, or aeson's words
def sh.read(+t: sh.T, +bs: List<&2, U32>) -> Result<&2, &2, String, J.js.Json>:
  sh.read.got(t, Nat.add(Nat.mul(2n, List.length(&2, U32, bs)), 16n), A.ae.parse(bs))

# Writing shapes
# --------------

def sh.f(+key: String, +t: sh.T) -> sh.F:
  sh.F{key, t}

def sh.mtext() -> sh.T:
  sh.May{sh.Text{}}

# fields by their type
def sh.t(k: String) -> sh.F:
  sh.F{k, sh.Text{}}

def sh.mt(k: String) -> sh.F:
  sh.F{k, sh.May{sh.Text{}}}

def sh.i(k: String) -> sh.F:
  sh.F{k, sh.Int{}}

def sh.mi(k: String) -> sh.F:
  sh.F{k, sh.May{sh.Int{}}}

def sh.i64(k: String) -> sh.F:
  sh.F{k, sh.I64{}}

def sh.mi64(k: String) -> sh.F:
  sh.F{k, sh.May{sh.I64{}}}

def sh.b(k: String) -> sh.F:
  sh.F{k, sh.Bool{}}

def sh.mb(k: String) -> sh.F:
  sh.F{k, sh.May{sh.Bool{}}}

def sh.ts(k: String) -> sh.F:
  sh.F{k, sh.Arr{sh.Text{}}}

def sh.i64s(k: String) -> sh.F:
  sh.F{k, sh.Arr{sh.I64{}}}

def sh.tm(k: String) -> sh.F:
  sh.F{k, sh.Time{}}

def sh.mtm(k: String) -> sh.F:
  sh.F{k, sh.May{sh.Time{}}}
