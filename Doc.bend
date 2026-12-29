import Base

# A JSON document as written
# ==========================
#
# What `Json.bend` reads is a value: a number is its digits and exponent
# (the case of the `e` and a `+` before the exponent are not kept), an
# object its keys and values. A document editor needs the text itself:
# `jd.*` reads RFC 8259 JSON into a tree that keeps
#
#   - a number as the TEXT the file wrote (`1.928e+06` stays `1.928e+06`,
#     `1385.0` stays `1385.0`),
#   - the members of an object in the file's order, duplicates included,
#   - strings unescaped (a `\u` pair joined into its character, a lone
#     surrogate as U+FFFD),
#
# says where a text stops being JSON (offset in characters, 1-based line and
# column, what was expected), and writes the tree back as Delphi's
# JSONReaderAndEditor writes it (`JsonNodeToText`: two spaces per level, one
# member or element per line, empty containers on one line, the line break a
# parameter; `EscapeJsonString`: the quote, the backslash and \b \f \n \r \t
# named, every other code point below U+0020 as \u%04x in lower case,
# everything else as itself).
#
# The port of aanalyzer-frontend-reflex's JsonDoc.hs (675129b0) reading and
# writing half; a node is addressed by its path of child indices from the
# root ([] is the root).
#
# Every def is prefixed `jd.` (a program's defs share one namespace).

# A node: its key (named: a member of an object; an array's element and the
# root have none) and its value.
type jd.Node is Data:
  jd.Node{name: String, named: Bool, val: jd.Val}

type jd.Val is Data:
  jd.Obj{cs: List<&2, jd.Node>}
  jd.Arr{cs: List<&2, jd.Node>}
  jd.Str{s: String}
  jd.Num{t: String}
  jd.Bool{b: Bool}
  jd.Null{}

# where a text stops being JSON: the offset in characters, the 1-based line
# and column there, and what was expected
type jd.Error is Data:
  jd.Error{offset: Nat, line: Nat, col: Nat, what: String}

type jd.Read is Data:
  jd.Ok{n: jd.Node}
  jd.Bad{e: jd.Error}

def jd.if(-A: Data, b: Bool, t: Unit -> A, e: Unit -> A) -> A:
  match b:
    case True{}:
      t(Unit{})
    case False{}:
      e(Unit{})

# Looking inside
# --------------

def jd.is.branch(n: jd.Node) -> Bool:
  match n:
    case jd.Node{k, d, jd.Obj{cs}}:
      True{}
    case jd.Node{k, d, jd.Arr{cs}}:
      True{}
    case x:
      False{}

def jd.children(n: jd.Node) -> List<&2, jd.Node>:
  match n:
    case jd.Node{k, d, jd.Obj{cs}}:
      cs
    case jd.Node{k, d, jd.Arr{cs}}:
      cs
    case x:
      []

def jd.name(n: jd.Node) -> String:
  match n:
    case jd.Node{k, d, v}:
      k

def jd.named(n: jd.Node) -> Bool:
  match n:
    case jd.Node{k, d, v}:
      d

def jd.val(n: jd.Node) -> jd.Val:
  match n:
    case jd.Node{k, d, v}:
      v

def jd.nth(cs: List<&2, jd.Node>, +i: Nat) -> Maybe<&2, jd.Node>:
  match cs i:
    case Nil{} x:
      None{}
    case Con{c, t} 0n:
      Some{c}
    case Con{c, t} 1n+j:
      jd.nth(t, j)

def jd.at.go(m: Maybe<&2, jd.Node>, k: jd.Node -> Maybe<&2, jd.Node>) -> Maybe<&2, jd.Node>:
  match m:
    case None{}:
      None{}
    case Some{c}:
      k(c)

# the node at a path (None: no such node)
def jd.at(p: List<&2, Nat>, n: jd.Node) -> Maybe<&2, jd.Node>:
  match p:
    case Nil{}:
      Some{n}
    case Con{+i, q}:
      jd.at.go(jd.nth(jd.children(n), i), c => jd.at(q, c))

# Reading
# -------

def jd.ws(+c: U32) -> Bool:
  U32.is_eq(c, 32) || U32.is_eq(c, 9) || U32.is_eq(c, 10) || U32.is_eq(c, 13)

def jd.digit(+c: U32) -> Bool:
  U32.is_ge(c, 48) && U32.is_le(c, 57)


# the first character's code (0: none)
def jd.head(+s: String) -> U32:
  match s:
    case SNil{}:
      0
    case SCon{Chr{+c}, t}:
      c

def jd.tail(s: String) -> String:
  match s:
    case SNil{}:
      ""
    case SCon{c, t}:
      t

def jd.take(+n: Nat, s: String) -> String:
  match n s:
    case 0n x:
      ""
    case 1n+m SNil{}:
      ""
    case 1n+m SCon{c, t}:
      SCon{c, jd.take(m, t)}

def jd.drop(+n: Nat, s: String) -> String:
  match n s:
    case 0n x:
      x
    case 1n+m SNil{}:
      ""
    case 1n+m SCon{c, t}:
      jd.drop(m, t)

# the white space s starts with, counted
def jd.nws(s: String) -> Nat:
  match s:
    case SNil{}:
      0n
    case SCon{Chr{+c}, t}:
      jd.if(Nat, jd.ws(c), u => Nat.add(jd.nws(t), 1n), u => 0n)

# s after its white space, by dropping it: a JavaScript build keeps the
# text it reads flat (the same characters consed again would have to be
# flattened on every read)
def jd.skip(+s: String) -> String:
  jd.drop(jd.nws(s), s)

def jd.ndigits(s: String) -> Nat:
  match s:
    case SNil{}:
      0n
    case SCon{Chr{+c}, t}:
      jd.if(Nat, jd.digit(c), u => Nat.add(jd.ndigits(t), 1n), u => 0n)

# a text read, and what follows it; or where it fails and why
type jd.T is Data:
  jd.TOk{s: String, rest: String}
  jd.TErr{at: String, what: String}

type jd.P is Data:
  jd.POk{n: jd.Node, rest: String}
  jd.PList{cs: List<&2, jd.Node>, rest: String}
  jd.PErr{at: String, what: String}

# what the reader reads next: a value (under its key, or none), a
# container's first member or element or its closing bracket, or the
# members (obj) or elements after one (acc: those read, reversed)
type jd.Mode is Data:
  jd.MVal{name: String, named: Bool}
  jd.MOpen{obj: Bool}
  jd.MItems{obj: Bool, acc: List<&2, jd.Node>}

# -?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?, kept as the text it is
def jd.num.exp(+t: String, +t3: String, +n: Nat) -> jd.T:
  +e = jd.head(t3)
  jd.if(jd.T, U32.is_eq(e, 101) || U32.is_eq(e, 69),
    u =>
      +r = jd.tail(t3)
      +s = jd.head(r)
      +sg = jd.if(Nat, U32.is_eq(s, 43) || U32.is_eq(s, 45), v => 1n, v => 0n)
      +d = jd.ndigits(jd.drop(sg, r))
      jd.if(jd.T, Nat.is_gt(d, 0n),
        v =>
          +k = Nat.add(n, Nat.add(1n, Nat.add(sg, d)))
          jd.TOk{jd.take(k, t), jd.drop(k, t)},
        v => jd.TErr{r, "expected a digit in the exponent"}),
    u => jd.TOk{jd.take(n, t), jd.drop(n, t)})

def jd.num.frac(+t: String, +t2: String, +n: Nat) -> jd.T:
  jd.if(jd.T, U32.is_eq(jd.head(t2), 46),
    u =>
      +r = jd.tail(t2)
      +d = jd.ndigits(r)
      jd.if(jd.T, Nat.is_gt(d, 0n),
        v => jd.num.exp(t, jd.drop(d, r), Nat.add(n, Nat.add(d, 1n))),
        v => jd.TErr{r, "expected a digit after the point"}),
    u => jd.num.exp(t, t2, n))

def jd.number(+t: String) -> jd.T:
  +neg = U32.is_eq(jd.head(t), 45)
  +sg = jd.if(Nat, neg, u => 1n, u => 0n)
  +t1 = jd.drop(sg, t)
  +c = jd.head(t1)
  +il = jd.if(Nat, U32.is_eq(c, 48), u => 1n, u => jd.ndigits(t1))
  jd.if(jd.T, Nat.is_eq(il, 0n),
    u => jd.TErr{t1, "expected a digit"},
    u => jd.num.frac(t, jd.drop(il, t1), Nat.add(sg, il)))

def jd.hexv(+c: U32) -> Maybe<&2, U32>:
  jd.if(Maybe<&2, U32>, jd.digit(c), u => Some{U32.sub(c, 48)},
    u => jd.if(Maybe<&2, U32>, U32.is_ge(c, 97) && U32.is_le(c, 102), v => Some{U32.sub(c, 87)},
      v => jd.if(Maybe<&2, U32>, U32.is_ge(c, 65) && U32.is_le(c, 70), w => Some{U32.sub(c, 55)},
        w => None{})))

# 4 hex digits: their value, and the text after them
type jd.H is Data:
  jd.HOk{v: U32, rest: String}
  jd.HNo{}

def jd.hex.got(h: Maybe<&2, U32>, k: U32 -> jd.H) -> jd.H:
  match h:
    case None{}:
      jd.HNo{}
    case Some{v}:
      k(v)

def jd.hex.go(+n: Nat, +acc: U32, s: String) -> jd.H:
  match n s:
    case 0n x:
      jd.HOk{acc, x}
    case 1n+m SNil{}:
      jd.HNo{}
    case 1n+m SCon{Chr{+c}, t}:
      jd.hex.got(jd.hexv(c), v => jd.hex.go(m, U32.add(U32.mul(acc, 16), v), t))

def jd.hex4(s: String) -> jd.H:
  jd.hex.go(4n, 0, s)

def jd.one(+c: U32) -> String:
  SCon{Chr{c}, SNil{}}

def jd.in(+c: U32, +lo: U32, +hi: U32) -> Bool:
  U32.is_ge(c, lo) && U32.is_le(c, hi)

# a low surrogate after a high one, as "\uDC00".."\uDFFF"
def jd.low(+hi: U32, +r1: String, h: jd.H) -> jd.T:
  match h:
    case jd.HOk{+lo, +r3}:
      jd.if(jd.T, jd.in(lo, 56320, 57343),
        u => jd.TOk{jd.one(U32.add(65536, U32.add(U32.mul(U32.sub(hi, 55296), 1024), U32.sub(lo, 56320)))), r3},
        u => jd.TOk{jd.one(65533), r1})
    case jd.HNo{}:
      jd.TOk{jd.one(65533), r1}

def jd.unit(+hi: U32, +r1: String) -> jd.T:
  jd.if(jd.T, jd.in(hi, 55296, 56319),
    u => jd.if(jd.T, U32.is_eq(jd.head(r1), 92) && U32.is_eq(jd.head(jd.tail(r1)), 117),
      v => jd.low(hi, r1, jd.hex4(jd.drop(2n, r1))),
      v => jd.TOk{jd.one(65533), r1}),
    u => jd.if(jd.T, jd.in(hi, 56320, 57343),
      v => jd.TOk{jd.one(65533), r1},
      v => jd.TOk{jd.one(hi), r1}))

def jd.uesc(+r: String, h: jd.H) -> jd.T:
  match h:
    case jd.HOk{+hi, +r1}:
      jd.unit(hi, r1)
    case jd.HNo{}:
      jd.TErr{r, "bad \\u escape"}

# after a backslash: what it stands for, and the text after it
def jd.escape(+r: String) -> jd.T:
  +c = jd.head(r)
  +t = jd.tail(r)
  jd.if(jd.T, U32.is_eq(c, 34) || U32.is_eq(c, 92) || U32.is_eq(c, 47), u => jd.TOk{jd.one(c), t},
  u => jd.if(jd.T, U32.is_eq(c, 98), v => jd.TOk{jd.one(8), t},
  v => jd.if(jd.T, U32.is_eq(c, 102), w => jd.TOk{jd.one(12), t},
  w => jd.if(jd.T, U32.is_eq(c, 110), x => jd.TOk{jd.one(10), t},
  x => jd.if(jd.T, U32.is_eq(c, 114), y => jd.TOk{jd.one(13), t},
  y => jd.if(jd.T, U32.is_eq(c, 116), z => jd.TOk{jd.one(9), t},
  z => jd.if(jd.T, U32.is_eq(c, 117), q => jd.uesc(t, jd.hex4(t)),
  q => jd.TErr{SCon{Chr{92}, r}, "bad escape in a string"})))))))

def jd.rev.onto(s: String, acc: String) -> String:
  match s:
    case SNil{}:
      acc
    case SCon{c, t}:
      jd.rev.onto(t, SCon{c, acc})

# after the opening quote, to after the closing one; acc: what is read,
# reversed
def jd.str.esc(e: jd.T, acc: String, k: String -> String -> jd.T) -> jd.T:
  match e:
    case jd.TOk{s, r}:
      k(r, jd.rev.onto(s, acc))
    case jd.TErr{at, w}:
      jd.TErr{at, w}

def jd.str(+f: Nat, +s: String, +acc: String) -> jd.T:
  match f s:
    case 0n x:
      jd.TErr{x, "unterminated string"}
    case 1n+g SNil{}:
      jd.TErr{"", "unterminated string"}
    case 1n+g SCon{Chr{+c}, +t}:
      jd.if(jd.T, U32.is_eq(c, 34), u => jd.TOk{String.reverse(acc), t},
        u => jd.if(jd.T, U32.is_eq(c, 92),
          v => jd.str.esc(jd.escape(t), acc, r => a => jd.str(g, r, a)),
          v => jd.if(jd.T, U32.is_lt(c, 32),
            w => jd.TErr{SCon{Chr{c}, t}, "control character in a string"},
            w => jd.str(g, t, SCon{Chr{c}, acc}))))

def jd.word(+t: String, +w: String) -> Bool:
  String.starts_with(t, w)

def jd.leaf(+name: String, +named: Bool, v: jd.Val, rest: String) -> jd.P:
  jd.POk{jd.Node{name, named, v}, rest}

def jd.p.str(+name: String, +named: Bool, r: jd.T) -> jd.P:
  match r:
    case jd.TOk{s, rest}:
      jd.POk{jd.Node{name, named, jd.Str{s}}, rest}
    case jd.TErr{at, w}:
      jd.PErr{at, w}

def jd.p.num(+name: String, +named: Bool, r: jd.T) -> jd.P:
  match r:
    case jd.TOk{s, rest}:
      jd.POk{jd.Node{name, named, jd.Num{s}}, rest}
    case jd.TErr{at, w}:
      jd.PErr{at, w}

# a container read (PList) as the node under its key
def jd.p.list(+name: String, +named: Bool, +obj: Bool, r: jd.P) -> jd.P:
  match r:
    case jd.PList{+cs, rest}:
      jd.POk{jd.Node{name, named, jd.if(jd.Val, obj, u => jd.Obj{cs}, u => jd.Arr{cs})}, rest}
    case jd.POk{n, rest}:
      jd.PErr{rest, "expected a container"}
    case jd.PErr{at, w}:
      jd.PErr{at, w}

# a member, after its key: the colon, then its value (k reads it: its key,
# the text after the colon)
def jd.member(k: jd.T, kont: String -> String -> jd.P) -> jd.P:
  match k:
    case jd.TErr{at, w}:
      jd.PErr{at, w}
    case jd.TOk{+key, +t1}:
      +s1 = jd.skip(t1)
      jd.if(jd.P, U32.is_eq(jd.head(s1), 58),
        u => kont(key, jd.tail(s1)),
        u => jd.PErr{s1, "expected ':'"})

# after one member or element: a comma and more (k reads them), or the
# closing bracket
def jd.next(+obj: Bool, +acc: List<&2, jd.Node>, p: jd.P, k: List<&2, jd.Node> -> String -> jd.P) -> jd.P:
  match p:
    case jd.PErr{at, w}:
      jd.PErr{at, w}
    case jd.PList{cs, rest}:
      jd.PErr{rest, "expected a value"}
    case jd.POk{+n, +t3}:
      +t4 = jd.skip(t3)
      +c = jd.head(t4)
      jd.if(jd.P, U32.is_eq(c, 44),
        u => k(Con{n, acc}, jd.tail(t4)),
        u => jd.if(jd.P, U32.is_eq(c, jd.if(U32, obj, v => 125, v => 93)),
          v => jd.PList{List.reverse(&2, jd.Node, Con{n, acc}), jd.tail(t4)},
          v => jd.PErr{t4, jd.if(String, obj, w => "expected ',' or '}'", w => "expected ',' or ']'")}))

# the reader: what m says, from t0; f: the fuel, more than the characters
# left (every second step reads one at least; a string's characters take
# one each)
def jd.go(+f: Nat, m: jd.Mode, +t0: String) -> jd.P:
  match f m:
    case 0n x:
      jd.PErr{t0, "nested too deep"}
    case 1n+g jd.MOpen{+obj}:
      +r = jd.skip(t0)
      jd.if(jd.P, U32.is_eq(jd.head(r), jd.if(U32, obj, u => 125, u => 93)),
        u => jd.PList{[], jd.tail(r)},
        u => jd.go(g, jd.MItems{obj, []}, r))
    case 1n+g jd.MItems{+obj, +acc}:
      +t = jd.skip(t0)
      jd.next(obj, acc,
        jd.if(jd.P, obj,
          u => jd.if(jd.P, U32.is_eq(jd.head(t), 34),
            v => jd.member(jd.str(g, jd.tail(t), ""), k => s => jd.go(g, jd.MVal{k, True{}}, s)),
            v => jd.PErr{t, "expected a key"}),
          u => jd.go(g, jd.MVal{"", False{}}, t)),
        a => s => jd.go(g, jd.MItems{obj, a}, s))
    case 1n+g jd.MVal{+name, +named}:
      +t = jd.skip(t0)
      +c = jd.head(t)
      +r = jd.tail(t)
      jd.if(jd.P, String.is_empty(t), u => jd.PErr{t, "unexpected end of the text"},
      u => jd.if(jd.P, U32.is_eq(c, 123), v => jd.p.list(name, named, True{}, jd.go(g, jd.MOpen{True{}}, r)),
      v => jd.if(jd.P, U32.is_eq(c, 91), w => jd.p.list(name, named, False{}, jd.go(g, jd.MOpen{False{}}, r)),
      w => jd.if(jd.P, U32.is_eq(c, 34), x => jd.p.str(name, named, jd.str(g, r, "")),
      x => jd.if(jd.P, jd.word(t, "true"), y => jd.leaf(name, named, jd.Bool{True{}}, jd.drop(4n, t)),
      y => jd.if(jd.P, jd.word(t, "false"), z => jd.leaf(name, named, jd.Bool{False{}}, jd.drop(5n, t)),
      z => jd.if(jd.P, jd.word(t, "null"), q => jd.leaf(name, named, jd.Null{}, jd.drop(4n, t)),
      q => jd.if(jd.P, U32.is_eq(c, 45) || jd.digit(c), o => jd.p.num(name, named, jd.number(t)),
      o => jd.PErr{t, "unexpected character"}))))))))

def jd.count.nl(s: String, +n: Nat) -> Nat:
  match s:
    case SNil{}:
      n
    case SCon{Chr{+c}, t}:
      jd.count.nl(t, jd.if(Nat, U32.is_eq(c, 10), u => Nat.add(n, 1n), u => n))

# the characters after the last line break
def jd.col(s: String, +n: Nat) -> Nat:
  match s:
    case SNil{}:
      n
    case SCon{Chr{+c}, t}:
      jd.col(t, jd.if(Nat, U32.is_eq(c, 10), u => 0n, u => Nat.add(n, 1n)))

# the line breaks and the column in the first k characters of s, walked
# once by a tail call (no copy of them: a long document's error stays
# within the stack)
def jd.lc(+k: Nat, s: String, +nl: Nat, +col: Nat) -> Nat & Nat:
  match k s:
    case 0n x:
      (nl, col)
    case 1n+m SNil{}:
      (nl, col)
    case 1n+m SCon{Chr{+c}, t}:
      jd.lc(m, t, jd.if(Nat, U32.is_eq(c, 10), u => Nat.add(nl, 1n), u => nl), jd.if(Nat, U32.is_eq(c, 10), u => 0n, u => Nat.add(col, 1n)))

def jd.error.of(+off: Nat, p: Nat & Nat, +what: String) -> jd.Error:
  match p:
    case (+nl, +col):
      jd.Error{off, Nat.add(nl, 1n), Nat.add(col, 1n), what}

def jd.error.at(+src: String, +at: String, +what: String) -> jd.Error:
  +off = Nat.sub(String.length(src), String.length(at))
  jd.error.of(off, jd.lc(off, src, 0n, 0n), what)

def jd.parse.end(+src: String, p: jd.P) -> jd.Read:
  match p:
    case jd.PErr{+at, +w}:
      jd.Bad{jd.error.at(src, at, w)}
    case jd.PList{cs, +rest}:
      jd.Bad{jd.error.at(src, rest, "expected a value")}
    case jd.POk{n, +rest}:
      +r = jd.skip(rest)
      jd.if(jd.Read, String.is_empty(r), u => jd.Ok{n},
        u => jd.Bad{jd.error.at(src, r, "text after the end of the document")})

# RFC 8259, strictly (what JSON.parse accepts): white space around the value,
# nothing else after it, no byte order mark
def jd.parse(+src: String) -> jd.Read:
  jd.parse.end(src, jd.go(Nat.add(Nat.mul(String.length(src), 2n), 4n), jd.MVal{"", False{}}, src))

# Writing
# -------

# a hex digit, lower case
def jd.hexd(+d: U32) -> U32:
  jd.if(U32, U32.is_lt(d, 10), u => U32.add(d, 48), u => U32.add(d, 87))

# EscapeJsonString's one character, reversed onto acc
def jd.esc.c(+c: U32, +acc: String) -> String:
  jd.if(String, U32.is_eq(c, 34), u => jd.rev.onto("\\\"", acc),
  u => jd.if(String, U32.is_eq(c, 92), v => jd.rev.onto("\\\\", acc),
  v => jd.if(String, U32.is_eq(c, 8), w => jd.rev.onto("\\b", acc),
  w => jd.if(String, U32.is_eq(c, 12), x => jd.rev.onto("\\f", acc),
  x => jd.if(String, U32.is_eq(c, 10), y => jd.rev.onto("\\n", acc),
  y => jd.if(String, U32.is_eq(c, 13), z => jd.rev.onto("\\r", acc),
  z => jd.if(String, U32.is_eq(c, 9), q => jd.rev.onto("\\t", acc),
  q => jd.if(String, U32.is_lt(c, 32), o => jd.rev.onto("\\u00" ++ jd.one(jd.hexd(U32.div(c, 16))) ++ jd.one(jd.hexd(U32.mod(c, 16))), acc),
  o => SCon{Chr{c}, acc}))))))))

def jd.esc.rev(s: String, acc: String) -> String:
  match s:
    case SNil{}:
      acc
    case SCon{Chr{+c}, t}:
      jd.esc.rev(t, jd.esc.c(c, acc))

def jd.escape.text(s: String) -> String:
  String.reverse(jd.esc.rev(s, ""))

def jd.pad(+ind: Nat) -> String:
  String.repeat("  ", ind)

def jd.key(+named: Bool, +k: String) -> String:
  jd.if(String, named, u => "\"" ++ jd.escape.text(k) ++ "\": ", u => "")

# a scalar's text as written (a branch's is written by jd.w)
def jd.scalar.text(v: jd.Val) -> String:
  match v:
    case jd.Str{s}:
      "\"" ++ jd.escape.text(s) ++ "\""
    case jd.Num{+t}:
      jd.if(String, String.is_empty(t), u => "0", u => t)
    case jd.Bool{b}:
      jd.if(String, b, u => "true", u => "false")
    case jd.Null{}:
      "null"
    case x:
      ""

# what comes before a node: a comma and a line break unless it is the
# first, the indent, its key; reversed onto acc
def jd.lead(+eol: String, +ind: Nat, first: Bool, +named: Bool, +k: String, acc: String) -> String:
  jd.rev.onto(jd.if(String, first, u => "", u => "," ++ eol) ++ jd.pad(ind) ++ jd.key(named, k), acc)

# a container: o and c on one line when empty, else o, the line break,
# the children (inner), a line break, the indent and c; reversed onto acc
def jd.box(+eol: String, +ind: Nat, +o: String, +c: String, empty: Bool, inner: String -> String, +acc: String) -> String:
  jd.if(String, empty,
    u => jd.rev.onto(o ++ c, acc),
    u => jd.rev.onto(eol ++ jd.pad(ind) ++ c, inner(jd.rev.onto(o ++ eol, acc))))

# the nodes xs, siblings at indent ind (first: none before them), written
# reversed onto acc: a loop over the siblings, going into a branch only as
# deep as the document nests
def jd.w(xs: List<&2, jd.Node>, +eol: String, +ind: Nat, first: Bool, acc: String) -> String:
  match xs:
    case Nil{}:
      acc
    case Con{jd.Node{+k, +d, jd.Obj{+cs}}, t}:
      jd.w(t, eol, ind, False{}, jd.box(eol, ind, "{", "}", List.is_empty(&2, jd.Node, cs), a => jd.w(cs, eol, Nat.add(ind, 1n), True{}, a), jd.lead(eol, ind, first, d, k, acc)))
    case Con{jd.Node{+k, +d, jd.Arr{+cs}}, t}:
      jd.w(t, eol, ind, False{}, jd.box(eol, ind, "[", "]", List.is_empty(&2, jd.Node, cs), a => jd.w(cs, eol, Nat.add(ind, 1n), True{}, a), jd.lead(eol, ind, first, d, k, acc)))
    case Con{jd.Node{+k, +d, v}, t}:
      jd.w(t, eol, ind, False{}, jd.rev.onto(jd.scalar.text(v), jd.lead(eol, ind, first, d, k, acc)))

# JsonNodeToText, with the line break eol ("\n" for a text view, "\r\n" for
# a saved file)
def jd.text(+eol: String, n: jd.Node) -> String:
  String.reverse(jd.w([n], eol, 0n, True{}, ""))

# what Save writes: the document and one final line break
def jd.save(+eol: String, n: jd.Node) -> String:
  jd.text(eol, n) ++ eol

# Edits
# -----

# the node at a path rewritten by f (None: taken out of its parent); a path
# that leads nowhere changes nothing
def jd.with.kids(n: jd.Node, cs: List<&2, jd.Node>) -> jd.Node:
  match n:
    case jd.Node{k, d, jd.Obj{old}}:
      jd.Node{k, d, jd.Obj{cs}}
    case jd.Node{k, d, jd.Arr{old}}:
      jd.Node{k, d, jd.Arr{cs}}
    case x:
      x

def jd.may.list(m: Maybe<&2, jd.Node>) -> List<&2, jd.Node>:
  match m:
    case None{}:
      []
    case Some{n}:
      [n]

# in a list of siblings, the one at i and then the path p under it
def jd.modify.kids(+p: List<&2, Nat>, cs: List<&2, jd.Node>, +i: Nat, f: jd.Node -> Maybe<&2, jd.Node>) -> List<&2, jd.Node>:
  match p cs i:
    case q Nil{} x:
      []
    case Nil{} Con{+c, t} 0n:
      List.append(&2, jd.Node, jd.may.list(f(c)), t)
    case Con{+j, js} Con{+c, t} 0n:
      Con{jd.with.kids(c, jd.modify.kids(js, jd.children(c), j, f)), t}
    case q Con{c, t} 1n+k:
      Con{c, jd.modify.kids(q, t, k, f)}

# the node at a path rewritten by f (None: taken out of its parent; the
# root stays); a path that leads nowhere changes nothing
def jd.modify(+p: List<&2, Nat>, f: jd.Node -> Maybe<&2, jd.Node>, +n: jd.Node) -> jd.Node:
  match p:
    case Nil{}:
      Maybe.default(&2, jd.Node, f(n), n)
    case Con{+i, q}:
      jd.with.kids(n, jd.modify.kids(q, jd.children(n), i, f))

# the node at a path and everything under it taken out; the siblings after
# it move up one (None: the root, which cannot go)
def jd.delete(+p: List<&2, Nat>, +n: jd.Node) -> Maybe<&2, jd.Node>:
  match p:
    case Nil{}:
      None{}
    case Con{+i, q}:
      Some{jd.modify(Con{i, q}, x => None{}, n)}
