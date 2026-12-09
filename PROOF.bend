# The proofs of PROPOSED.bend. Nothing here is trusted: `bend PROOF.bend`
# checks every def, `--verdict` rechecks them with BendTT's kernel.

import Base
import ./Json.bend as J
import ./PROPOSED.bend as Proposed

def Proposed.run_append(a, b, st):
  match a:
    case SNil{}:
      {==}
    case SCon{Chr{+c}, t}:
      Proposed.run_append(t, b, J.js.step(st, c))

# js.show, the loop, is js.show.spec
# ----------------------------------
#
# The loop writes each piece's text reversed onto what it has written
# (js.rev.onto), so what it writes, reversed onto the rest, is what
# js.items writes before the rest (w_items). For that: reversing a piece
# onto a text and the whole onto the rest is the text, then the piece and
# the rest (rev_append); each piece's writer, given the rest, writes its
# own text before it (the dist_ lemmas: F(x, X ++ y) is F(x, X) ++ y); a
# string's characters, a lead's comma and key, likewise reversed.

# R(R(s, a), y) is R(a, s ++ y)
law rev_append:
  for +s: String
  for +a: String
  for +y: String
  {J.js.rev.onto(J.js.rev.onto(s, a), y) == J.js.rev.onto(a, String.append(s, y)) : String}

def rev_append(s, a, y):
  match s:
    case SNil{}:
      {==}
    case SCon{+h, +t}:
      rev_append(t, SCon{h, a}, y)

law dist_esc_hi:
  for +q: Bool
  for +b: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.esc.hi(q, b, c, String.append(x, y)) == String.append(J.js.esc.hi(q, b, c, x), y) : String}

def dist_esc_hi(q, b, c, x, y):
  match q b:
    case True{} _:
      {==}
    case False{} True{}:
      {==}
    case False{} False{}:
      {==}

law dist_c31:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c31(hit, c, String.append(x, y)) == String.append(J.js.c31(hit, c, x), y) : String}

def dist_c31(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_esc_hi(U32.is_eq(c, 34), U32.is_eq(c, 92), c, x, y)

law dist_c30:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c30(hit, c, String.append(x, y)) == String.append(J.js.c30(hit, c, x), y) : String}

def dist_c30(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c31(U32.is_eq(c, 31), c, x, y)

law dist_c29:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c29(hit, c, String.append(x, y)) == String.append(J.js.c29(hit, c, x), y) : String}

def dist_c29(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c30(U32.is_eq(c, 30), c, x, y)

law dist_c28:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c28(hit, c, String.append(x, y)) == String.append(J.js.c28(hit, c, x), y) : String}

def dist_c28(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c29(U32.is_eq(c, 29), c, x, y)

law dist_c27:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c27(hit, c, String.append(x, y)) == String.append(J.js.c27(hit, c, x), y) : String}

def dist_c27(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c28(U32.is_eq(c, 28), c, x, y)

law dist_c26:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c26(hit, c, String.append(x, y)) == String.append(J.js.c26(hit, c, x), y) : String}

def dist_c26(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c27(U32.is_eq(c, 27), c, x, y)

law dist_c25:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c25(hit, c, String.append(x, y)) == String.append(J.js.c25(hit, c, x), y) : String}

def dist_c25(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c26(U32.is_eq(c, 26), c, x, y)

law dist_c24:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c24(hit, c, String.append(x, y)) == String.append(J.js.c24(hit, c, x), y) : String}

def dist_c24(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c25(U32.is_eq(c, 25), c, x, y)

law dist_c23:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c23(hit, c, String.append(x, y)) == String.append(J.js.c23(hit, c, x), y) : String}

def dist_c23(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c24(U32.is_eq(c, 24), c, x, y)

law dist_c22:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c22(hit, c, String.append(x, y)) == String.append(J.js.c22(hit, c, x), y) : String}

def dist_c22(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c23(U32.is_eq(c, 23), c, x, y)

law dist_c21:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c21(hit, c, String.append(x, y)) == String.append(J.js.c21(hit, c, x), y) : String}

def dist_c21(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c22(U32.is_eq(c, 22), c, x, y)

law dist_c20:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c20(hit, c, String.append(x, y)) == String.append(J.js.c20(hit, c, x), y) : String}

def dist_c20(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c21(U32.is_eq(c, 21), c, x, y)

law dist_c19:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c19(hit, c, String.append(x, y)) == String.append(J.js.c19(hit, c, x), y) : String}

def dist_c19(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c20(U32.is_eq(c, 20), c, x, y)

law dist_c18:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c18(hit, c, String.append(x, y)) == String.append(J.js.c18(hit, c, x), y) : String}

def dist_c18(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c19(U32.is_eq(c, 19), c, x, y)

law dist_c17:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c17(hit, c, String.append(x, y)) == String.append(J.js.c17(hit, c, x), y) : String}

def dist_c17(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c18(U32.is_eq(c, 18), c, x, y)

law dist_c16:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c16(hit, c, String.append(x, y)) == String.append(J.js.c16(hit, c, x), y) : String}

def dist_c16(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c17(U32.is_eq(c, 17), c, x, y)

law dist_c15:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c15(hit, c, String.append(x, y)) == String.append(J.js.c15(hit, c, x), y) : String}

def dist_c15(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c16(U32.is_eq(c, 16), c, x, y)

law dist_c14:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c14(hit, c, String.append(x, y)) == String.append(J.js.c14(hit, c, x), y) : String}

def dist_c14(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c15(U32.is_eq(c, 15), c, x, y)

law dist_c13:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c13(hit, c, String.append(x, y)) == String.append(J.js.c13(hit, c, x), y) : String}

def dist_c13(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c14(U32.is_eq(c, 14), c, x, y)

law dist_c12:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c12(hit, c, String.append(x, y)) == String.append(J.js.c12(hit, c, x), y) : String}

def dist_c12(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c13(U32.is_eq(c, 13), c, x, y)

law dist_c11:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c11(hit, c, String.append(x, y)) == String.append(J.js.c11(hit, c, x), y) : String}

def dist_c11(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c12(U32.is_eq(c, 12), c, x, y)

law dist_c10:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c10(hit, c, String.append(x, y)) == String.append(J.js.c10(hit, c, x), y) : String}

def dist_c10(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c11(U32.is_eq(c, 11), c, x, y)

law dist_c9:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c9(hit, c, String.append(x, y)) == String.append(J.js.c9(hit, c, x), y) : String}

def dist_c9(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c10(U32.is_eq(c, 10), c, x, y)

law dist_c8:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c8(hit, c, String.append(x, y)) == String.append(J.js.c8(hit, c, x), y) : String}

def dist_c8(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c9(U32.is_eq(c, 9), c, x, y)

law dist_c7:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c7(hit, c, String.append(x, y)) == String.append(J.js.c7(hit, c, x), y) : String}

def dist_c7(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c8(U32.is_eq(c, 8), c, x, y)

law dist_c6:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c6(hit, c, String.append(x, y)) == String.append(J.js.c6(hit, c, x), y) : String}

def dist_c6(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c7(U32.is_eq(c, 7), c, x, y)

law dist_c5:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c5(hit, c, String.append(x, y)) == String.append(J.js.c5(hit, c, x), y) : String}

def dist_c5(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c6(U32.is_eq(c, 6), c, x, y)

law dist_c4:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c4(hit, c, String.append(x, y)) == String.append(J.js.c4(hit, c, x), y) : String}

def dist_c4(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c5(U32.is_eq(c, 5), c, x, y)

law dist_c3:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c3(hit, c, String.append(x, y)) == String.append(J.js.c3(hit, c, x), y) : String}

def dist_c3(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c4(U32.is_eq(c, 4), c, x, y)

law dist_c2:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c2(hit, c, String.append(x, y)) == String.append(J.js.c2(hit, c, x), y) : String}

def dist_c2(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c3(U32.is_eq(c, 3), c, x, y)

law dist_c1:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c1(hit, c, String.append(x, y)) == String.append(J.js.c1(hit, c, x), y) : String}

def dist_c1(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c2(U32.is_eq(c, 2), c, x, y)

law dist_c0:
  for +hit: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.c0(hit, c, String.append(x, y)) == String.append(J.js.c0(hit, c, x), y) : String}

def dist_c0(hit, c, x, y):
  match hit:
    case True{}:
      {==}
    case False{}:
      dist_c1(U32.is_eq(c, 1), c, x, y)

law dist_esc_char:
  for +lo: Bool
  for +c: U32
  for +x: String
  for +y: String
  {J.js.esc.char(lo, c, String.append(x, y)) == String.append(J.js.esc.char(lo, c, x), y) : String}

def dist_esc_char(lo, c, x, y):
  match lo:
    case True{}:
      dist_c0(U32.is_eq(c, 0), c, x, y)
    case False{}:
      dist_esc_hi(U32.is_eq(c, 34), U32.is_eq(c, 92), c, x, y)

law dist_digits:
  for +ds: List<&2, J.js.D>
  for +x: String
  for +y: String
  {J.js.digits(ds, String.append(x, y)) == String.append(J.js.digits(ds, x), y) : String}

def dist_digits(ds, x, y):
  match ds:
    case Nil{}:
      {==}
    case Con{+d, +t}:
      %dist_digits(t, x, y) : {SCon{Chr{J.js.d.code(d)}, J.js.digits(t, String.append(x, y))} == SCon{Chr{J.js.d.code(d)}, _} : String}
      {==}

law dist_minus:
  for +neg: Bool
  for +x: String
  for +y: String
  {J.js.minus(neg, String.append(x, y)) == String.append(J.js.minus(neg, x), y) : String}

def dist_minus(neg, x, y):
  match neg:
    case True{}:
      {==}
    case False{}:
      {==}

law dist_frac:
  for +fs: List<&2, J.js.D>
  for +x: String
  for +y: String
  {J.js.frac(fs, String.append(x, y)) == String.append(J.js.frac(fs, x), y) : String}

def dist_frac(fs, x, y):
  match fs:
    case Nil{}:
      {==}
    case Con{+d, +t}:
      %dist_digits(Con{d, t}, x, y) : {SCon{Chr{46}, J.js.digits(Con{d, t}, String.append(x, y))} == SCon{Chr{46}, _} : String}
      {==}

law dist_exp:
  for +e: J.js.Exp
  for +x: String
  for +y: String
  {J.js.exp(e, String.append(x, y)) == String.append(J.js.exp(e, x), y) : String}

def dist_exp(e, x, y):
  match e:
    case J.js.ENone{}:
      {==}
    case J.js.ESome{+neg, +d, +ds}:
      %dist_minus(neg, J.js.digits(Con{d, ds}, x), y) : {SCon{Chr{101}, J.js.minus(neg, J.js.digits(Con{d, ds}, String.append(x, y)))} == SCon{Chr{101}, _} : String}
      %dist_digits(Con{d, ds}, x, y) : {SCon{Chr{101}, J.js.minus(neg, J.js.digits(Con{d, ds}, String.append(x, y)))} == SCon{Chr{101}, J.js.minus(neg, _)} : String}
      {==}

law dist_num:
  for +n: J.js.Num
  for +x: String
  for +y: String
  {J.js.num(n, String.append(x, y)) == String.append(J.js.num(n, x), y) : String}

def dist_num(n, x, y):
  match n:
    case J.js.N{+neg, +d, +ds, +fs, +e}:
      %dist_minus(neg, J.js.digits(Con{d, ds}, J.js.frac(fs, J.js.exp(e, x))), y) : {J.js.num(J.js.N{neg, d, ds, fs, e}, String.append(x, y)) == _ : String}
      %dist_digits(Con{d, ds}, J.js.frac(fs, J.js.exp(e, x)), y) : {J.js.num(J.js.N{neg, d, ds, fs, e}, String.append(x, y)) == J.js.minus(neg, _) : String}
      %dist_frac(fs, J.js.exp(e, x), y) : {J.js.num(J.js.N{neg, d, ds, fs, e}, String.append(x, y)) == J.js.minus(neg, J.js.digits(Con{d, ds}, _)) : String}
      %dist_exp(e, x, y) : {J.js.num(J.js.N{neg, d, ds, fs, e}, String.append(x, y)) == J.js.minus(neg, J.js.digits(Con{d, ds}, J.js.frac(fs, _))) : String}
      {==}

law dist_bool:
  for +b: Bool
  for +x: String
  for +y: String
  {J.js.bool(b, String.append(x, y)) == String.append(J.js.bool(b, x), y) : String}

def dist_bool(b, x, y):
  match b:
    case True{}:
      {==}
    case False{}:
      {==}

# a string's escaped characters, reversed onto a, then onto y: a, then the
# escaped string before y
law esc_rev:
  for +s: String
  for +a: String
  for +y: String
  {J.js.rev.onto(J.js.esc.rev(s, a), y) == J.js.rev.onto(a, J.js.esc(s, y)) : String}

def esc_rev(s, a, y):
  match s:
    case SNil{}:
      {==}
    case SCon{Chr{+c}, +t}:
      %Equal.sym(String, J.js.esc.char(U32.is_lt(c, 32), c, J.js.esc(t, y)), String.append(J.js.esc.char(U32.is_lt(c, 32), c, ""), J.js.esc(t, y)), dist_esc_char(U32.is_lt(c, 32), c, "", J.js.esc(t, y))) : {J.js.rev.onto(J.js.esc.rev(SCon{Chr{c}, t}, a), y) == J.js.rev.onto(a, _) : String}
      %rev_append(J.js.esc.char(U32.is_lt(c, 32), c, ""), a, J.js.esc(t, y)) : {J.js.rev.onto(J.js.esc.rev(SCon{Chr{c}, t}, a), y) == _ : String}
      esc_rev(t, J.js.rev.onto(J.js.esc.char(U32.is_lt(c, 32), c, ""), a), y)

# what comes before a value, reversed onto acc, then onto what f writes
# given the keys after it: acc, then the lead js.lead writes before f's
law lead_rev:
  for +first: Bool
  for +obj: Bool
  for +ks: List<&2, String>
  for +acc: String
  for f: List<&2, String> -> String
  {J.js.rev.onto(J.js.lead.rev(first, obj, ks, acc), f(J.js.k.next(obj, ks))) == J.js.rev.onto(acc, J.js.lead(first, obj, ks, f)) : String}

def lead_rev(first, obj, ks, acc, f):
  match first obj ks:
    case True{} False{} k:
      {==}
    case False{} False{} k:
      {==}
    case True{} True{} Nil{}:
      {==}
    case False{} True{} Nil{}:
      {==}
    case True{} True{} Con{+k, +kt}:
      esc_rev(k, SCon{Chr{34}, acc}, SCon{Chr{34}, SCon{Chr{58}, f(kt)}})
    case False{} True{} Con{+k, +kt}:
      esc_rev(k, SCon{Chr{34}, SCon{Chr{44}, acc}}, SCon{Chr{34}, SCon{Chr{58}, f(kt)}})

# the values' text, written by the loop reversed onto acc, then reversed
# onto out: acc, then what js.items writes before out
law w_items:
  for xs: List<&2, J.js.Json>
  for +ks: List<&2, String>
  for +obj: Bool
  for +first: Bool
  for +acc: String
  for +out: String
  {J.js.rev.onto(J.js.w(xs, ks, obj, first, acc), out) == J.js.rev.onto(acc, J.js.items(xs, ks, obj, first, out)) : String}

def w_items(xs, ks, obj, first, acc, out):
  match xs:
    case Nil{}:
      {==}
    case Con{J.js.Null{}, +t}:
      %lead_rev(first, obj, ks, acc, kt => String.append("null", J.js.items(t, kt, obj, False{}, out))) : {J.js.rev.onto(J.js.w(Con{J.js.Null{}, t}, ks, obj, first, acc), out) == _ : String}
      %rev_append("null", J.js.lead.rev(first, obj, ks, acc), J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out)) : {J.js.rev.onto(J.js.w(Con{J.js.Null{}, t}, ks, obj, first, acc), out) == _ : String}
      w_items(t, J.js.k.next(obj, ks), obj, False{}, J.js.rev.onto("null", J.js.lead.rev(first, obj, ks, acc)), out)
    case Con{J.js.Bool{+b}, +t}:
      %lead_rev(first, obj, ks, acc, kt => J.js.bool(b, J.js.items(t, kt, obj, False{}, out))) : {J.js.rev.onto(J.js.w(Con{J.js.Bool{b}, t}, ks, obj, first, acc), out) == _ : String}
      %Equal.sym(String, J.js.bool(b, J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out)), String.append(J.js.bool(b, ""), J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out)), dist_bool(b, "", J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out))) : {J.js.rev.onto(J.js.w(Con{J.js.Bool{b}, t}, ks, obj, first, acc), out) == J.js.rev.onto(J.js.lead.rev(first, obj, ks, acc), _) : String}
      %rev_append(J.js.bool(b, ""), J.js.lead.rev(first, obj, ks, acc), J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out)) : {J.js.rev.onto(J.js.w(Con{J.js.Bool{b}, t}, ks, obj, first, acc), out) == _ : String}
      w_items(t, J.js.k.next(obj, ks), obj, False{}, J.js.rev.onto(J.js.bool(b, ""), J.js.lead.rev(first, obj, ks, acc)), out)
    case Con{J.js.Number{+n}, +t}:
      %lead_rev(first, obj, ks, acc, kt => J.js.num(n, J.js.items(t, kt, obj, False{}, out))) : {J.js.rev.onto(J.js.w(Con{J.js.Number{n}, t}, ks, obj, first, acc), out) == _ : String}
      %Equal.sym(String, J.js.num(n, J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out)), String.append(J.js.num(n, ""), J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out)), dist_num(n, "", J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out))) : {J.js.rev.onto(J.js.w(Con{J.js.Number{n}, t}, ks, obj, first, acc), out) == J.js.rev.onto(J.js.lead.rev(first, obj, ks, acc), _) : String}
      %rev_append(J.js.num(n, ""), J.js.lead.rev(first, obj, ks, acc), J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out)) : {J.js.rev.onto(J.js.w(Con{J.js.Number{n}, t}, ks, obj, first, acc), out) == _ : String}
      w_items(t, J.js.k.next(obj, ks), obj, False{}, J.js.rev.onto(J.js.num(n, ""), J.js.lead.rev(first, obj, ks, acc)), out)
    case Con{J.js.Str{+s}, +t}:
      %lead_rev(first, obj, ks, acc, kt => J.js.quote(s, J.js.items(t, kt, obj, False{}, out))) : {J.js.rev.onto(J.js.w(Con{J.js.Str{s}, t}, ks, obj, first, acc), out) == _ : String}
      %esc_rev(s, SCon{Chr{34}, J.js.lead.rev(first, obj, ks, acc)}, SCon{Chr{34}, J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out)}) : {J.js.rev.onto(J.js.w(Con{J.js.Str{s}, t}, ks, obj, first, acc), out) == _ : String}
      w_items(t, J.js.k.next(obj, ks), obj, False{}, SCon{Chr{34}, J.js.esc.rev(s, SCon{Chr{34}, J.js.lead.rev(first, obj, ks, acc)})}, out)
    case Con{J.js.Arr{+ys}, +t}:
      %lead_rev(first, obj, ks, acc, kt => SCon{Chr{91}, J.js.items(ys, [], False{}, True{}, SCon{Chr{93}, J.js.items(t, kt, obj, False{}, out)})}) : {J.js.rev.onto(J.js.w(Con{J.js.Arr{ys}, t}, ks, obj, first, acc), out) == _ : String}
      %w_items(ys, [], False{}, True{}, SCon{Chr{91}, J.js.lead.rev(first, obj, ks, acc)}, SCon{Chr{93}, J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out)}) : {J.js.rev.onto(J.js.w(Con{J.js.Arr{ys}, t}, ks, obj, first, acc), out) == _ : String}
      w_items(t, J.js.k.next(obj, ks), obj, False{}, SCon{Chr{93}, J.js.w(ys, [], False{}, True{}, SCon{Chr{91}, J.js.lead.rev(first, obj, ks, acc)})}, out)
    case Con{J.js.Obj{+yks, +yvs}, +t}:
      %lead_rev(first, obj, ks, acc, kt => SCon{Chr{123}, J.js.items(yvs, yks, True{}, True{}, SCon{Chr{125}, J.js.items(t, kt, obj, False{}, out)})}) : {J.js.rev.onto(J.js.w(Con{J.js.Obj{yks, yvs}, t}, ks, obj, first, acc), out) == _ : String}
      %w_items(yvs, yks, True{}, True{}, SCon{Chr{123}, J.js.lead.rev(first, obj, ks, acc)}, SCon{Chr{125}, J.js.items(t, J.js.k.next(obj, ks), obj, False{}, out)}) : {J.js.rev.onto(J.js.w(Con{J.js.Obj{yks, yvs}, t}, ks, obj, first, acc), out) == _ : String}
      w_items(t, J.js.k.next(obj, ks), obj, False{}, SCon{Chr{125}, J.js.w(yvs, yks, True{}, True{}, SCon{Chr{123}, J.js.lead.rev(first, obj, ks, acc)})}, out)

def Proposed.show_spec(j):
  w_items([j], [], False{}, True{}, "", "")
