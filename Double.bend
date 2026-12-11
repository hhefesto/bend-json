import Base

# Double: IEEE 754 binary64 numbers, computed and written as GHC's Double
# is (a chart's coordinates in a Reflex page: sums, products and quotients
# of small numbers, cos and sin, written by showFFloat).
#
# What it means: a Double is (-1)^neg * m * 2^(e - 4000), m a natural of 53
# bits (from 2^52 to 2^53-1), or 0 (a zero keeps its sign). Each operation
# is worked out exactly on big naturals, then rounded to the nearest Double
# (ties to the even one), as IEEE 754 asks of + - * / and as GHC's Double
# does them. cos and sin are the Double nearest the true value: a Taylor
# series in fixed point at 2^-200 (|x| below 2^9 or so: the series is
# summed term by term), whose error is ~2^-190, far below half an ulp, so
# the rounding is the true one but where the value lies within that of a
# halfway point (it never did in the charts' cases). GHC calls the C
# library's cos and sin (glibc's, in V8 too), which are not always
# correctly rounded: of the 344 angles of probe/double-oracle.hs, glibc's
# cos is 1 ulp off on one (cos(-1.4123966972021338)); this module gives the
# nearest there, so a page's number differs from GHC's only when such a
# miss also lies within an ulp of a written decimal's halfway point.
# fixed d x is showFFloat (Just d) x: floatToDigits's shortest digits
# (Burger and Dybvig, as GHC.Float has them), rounded to d decimals with
# GHC's roundTo (half to even, on those digits). read s is the Double
# nearest a number's text (JSON's, or Haskell's show of a Double), as
# Haskell's read makes it.
#
# Not kept: subnormals, infinities, NaN (a result past 2^1024 or below
# 2^-1022 keeps its exponent), and the range is what the exponent's offset
# allows (2^-4000 to 2^large): a chart's numbers are far inside it.
#
# Big naturals are little-endian lists of 16-bit limbs, no zero limb on top
# ([] is 0): Bend's Nat stops past 2^48, and a limb times a factor below
# 2^30 stays below that.
#
# Every def is prefixed `db.` (a program's defs share one namespace).

# A choice whose branches are computed only when taken
def db.if(-A: Data, b: Bool, t: Unit -> A, e: Unit -> A) -> A:
  match b:
    case True{}:
      t(Unit{})
    case False{}:
      e(Unit{})

# Big naturals
# ------------

def db.n.drop0(xs: List<&2, Nat>) -> List<&2, Nat>:
  match xs:
    case Nil{}:
      []
    case Con{x, +t}:
      match x:
        case 0n:
          db.n.drop0(t)
        case 1n+p:
          Con{1n+p, t}

# no zero limb on top
def db.n.norm(xs: List<&2, Nat>) -> List<&2, Nat>:
  List.reverse(&2, Nat, db.n.drop0(List.reverse(&2, Nat, xs)))

def db.n.is0(xs: List<&2, Nat>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case Con{x, t}:
      False{}

def db.n.low(xs: List<&2, Nat>) -> Nat:
  match xs:
    case Nil{}:
      0n
    case Con{x, t}:
      x

# a Nat (below 2^48)
def db.n.of(+n: Nat) -> List<&2, Nat>:
  db.n.norm([Nat.mod(n, 65536n), Nat.mod(Nat.div(n, 65536n), 65536n), Nat.div(Nat.div(n, 65536n), 65536n)])

def db.n.addk(a: List<&2, Nat>, +k: Nat) -> List<&2, Nat>:
  match a:
    case Nil{}:
      db.n.of(k)
    case Con{+x, t}:
      +s = Nat.add(x, k)
      Nat.mod(s, 65536n) <> db.n.addk(t, Nat.div(s, 65536n))

def db.n.add(a: List<&2, Nat>, b: List<&2, Nat>, +c: Nat) -> List<&2, Nat>:
  match a b:
    case Nil{} y:
      db.n.addk(y, c)
    case Con{x, t} Nil{}:
      db.n.addk(Con{x, t}, c)
    case Con{+x, t} Con{+y, u}:
      +s = Nat.add(Nat.add(x, y), c)
      Nat.mod(s, 65536n) <> db.n.add(t, u, Nat.div(s, 65536n))

def db.n.borrow(+s: Nat) -> Nat:
  Bool.pick(Nat, Nat.is_lt(s, 65536n), 1n, 0n)

def db.n.sub.go(a: List<&2, Nat>, b: List<&2, Nat>, +br: Nat) -> List<&2, Nat>:
  match a b:
    case Nil{} y:
      []
    case Con{+x, t} Nil{}:
      +s = Nat.sub(Nat.add(x, 65536n), br)
      Nat.mod(s, 65536n) <> db.n.sub.go(t, [], db.n.borrow(s))
    case Con{+x, t} Con{+y, u}:
      +s = Nat.sub(Nat.sub(Nat.add(x, 65536n), y), br)
      Nat.mod(s, 65536n) <> db.n.sub.go(t, u, db.n.borrow(s))

# a - b, a at least b
def db.n.sub(a: List<&2, Nat>, b: List<&2, Nat>) -> List<&2, Nat>:
  db.n.norm(db.n.sub.go(a, b, 0n))

# (from the top limb, the lengths the same)
def db.n.cmp.top(ra: List<&2, Nat>, rb: List<&2, Nat>) -> U32:
  match ra rb:
    case Con{+x, t} Con{+y, u}:
      db.if(U32, Nat.is_lt(x, y), v => 0, v => db.if(U32, Nat.is_gt(x, y), w => 2, w => db.n.cmp.top(t, u)))
    case p q:
      1

# 0: a < b, 1: a = b, 2: a > b
def db.n.cmp(+a: List<&2, Nat>, +b: List<&2, Nat>) -> U32:
  +la = List.length(&2, Nat, a)
  +lb = List.length(&2, Nat, b)
  db.if(U32, Nat.is_lt(la, lb), v => 0, v => db.if(U32, Nat.is_gt(la, lb), w => 2, w => db.n.cmp.top(List.reverse(&2, Nat, a), List.reverse(&2, Nat, b))))

def db.n.mulk.go(a: List<&2, Nat>, +k: Nat, +c: Nat) -> List<&2, Nat>:
  match a:
    case Nil{}:
      db.n.of(c)
    case Con{+x, t}:
      +s = Nat.add(Nat.mul(x, k), c)
      Nat.mod(s, 65536n) <> db.n.mulk.go(t, k, Nat.div(s, 65536n))

# a times k (below 2^30)
def db.n.mulk(+a: List<&2, Nat>, +k: Nat) -> List<&2, Nat>:
  db.if(List<&2, Nat>, Nat.is_eq(k, 0n), v => [], v => db.n.mulk.go(a, k, 0n))

def db.n.up(xs: List<&2, Nat>) -> List<&2, Nat>:
  match xs:
    case Nil{}:
      []
    case Con{x, t}:
      0n <> Con{x, t}

def db.n.mul(+a: List<&2, Nat>, b: List<&2, Nat>) -> List<&2, Nat>:
  match b:
    case Nil{}:
      []
    case Con{+y, t}:
      db.n.add(db.n.mulk(a, y), db.n.up(db.n.mul(a, t)), 0n)

def db.n.zeros(n: Nat, +xs: List<&2, Nat>) -> List<&2, Nat>:
  match n:
    case 0n:
      xs
    case 1n+p:
      0n <> db.n.zeros(p, xs)

def db.pow2(n: Nat) -> Nat:
  match n:
    case 0n:
      1n
    case 1n+p:
      Nat.mul(2n, db.pow2(p))

def db.n.shl(+a: List<&2, Nat>, +n: Nat) -> List<&2, Nat>:
  db.if(List<&2, Nat>, db.n.is0(a), v => [], v => db.n.zeros(Nat.div(n, 16n), db.n.mulk(a, db.pow2(Nat.mod(n, 16n)))))

# a quotient by a small number, and its remainder
type db.QR is Data:
  db.QR{+q: List<&2, Nat>, +r: Nat}

def db.qr.q(d: db.QR) -> List<&2, Nat>:
  match d:
    case db.QR{q, r}:
      q

# (from the top limb: the quotient's limbs come highest first, each put
# below those before it)
def db.n.divk.go(hi: List<&2, Nat>, +k: Nat, +r: Nat, +q: List<&2, Nat>) -> db.QR:
  match hi:
    case Nil{}:
      db.QR{db.n.norm(q), r}
    case Con{+x, t}:
      +s = Nat.add(Nat.mul(r, 65536n), x)
      db.n.divk.go(t, k, Nat.mod(s, k), Nat.div(s, k) <> q)

# a divided by k (1 to 2^30)
def db.n.divk(+a: List<&2, Nat>, +k: Nat) -> db.QR:
  db.n.divk.go(List.reverse(&2, Nat, a), k, 0n, [])

# a shifted right, and whether a bit shifted out was set
type db.SR is Data:
  db.SR{+q: List<&2, Nat>, +sticky: Bool}

def db.sr.q(d: db.SR) -> List<&2, Nat>:
  match d:
    case db.SR{q, s}:
      q

def db.n.drop.limbs(n: Nat, a: List<&2, Nat>, +st: Bool) -> db.SR:
  match n a:
    case 0n x:
      db.SR{x, st}
    case 1n+p Nil{}:
      db.SR{[], st}
    case 1n+p Con{+x, t}:
      db.n.drop.limbs(p, t, st || Bool.not(Nat.is_eq(x, 0n)))

def db.n.shr.qr(d: db.QR, +st: Bool) -> db.SR:
  match d:
    case db.QR{+q, +r}:
      db.SR{q, st || Bool.not(Nat.is_eq(r, 0n))}

def db.n.shr.bits(d: db.SR, +b: Nat) -> db.SR:
  match d:
    case db.SR{+q, +st}:
      db.n.shr.qr(db.n.divk(q, db.pow2(b)), st)

def db.n.shr(+a: List<&2, Nat>, +n: Nat) -> db.SR:
  db.n.shr.bits(db.n.drop.limbs(Nat.div(n, 16n), a, False{}), Nat.mod(n, 16n))

def db.nbits(f: Nat, +n: Nat) -> Nat:
  match f:
    case 0n:
      0n
    case 1n+g:
      db.if(Nat, Nat.is_eq(n, 0n), v => 0n, v => Nat.add(1n, db.nbits(g, Nat.div(n, 2n))))

def db.n.bits.top(ra: List<&2, Nat>, +len: Nat) -> Nat:
  match ra:
    case Nil{}:
      0n
    case Con{+x, t}:
      Nat.add(Nat.mul(16n, Nat.sub(len, 1n)), db.nbits(17n, x))

# how many bits a takes
def db.n.bits(+a: List<&2, Nat>) -> Nat:
  db.n.bits.top(List.reverse(&2, Nat, a), List.length(&2, Nat, a))

# a quotient of big naturals and its remainder
type db.DM is Data:
  db.DM{+q: List<&2, Nat>, +r: List<&2, Nat>}

# (bit i of the quotient, from the highest down: b shifted by i taken from
# the remainder when it fits)
def db.n.dm.go(f: Nat, +i: Nat, +b: List<&2, Nat>, +r: List<&2, Nat>, +q: List<&2, Nat>) -> db.DM:
  match f:
    case 0n:
      db.DM{q, r}
    case 1n+g:
      +bs = db.n.shl(b, i)
      +fits = Bool.not(U32.is_eq(db.n.cmp(bs, r), 2))
      db.n.dm.go(g, Nat.sub(i, 1n), b, db.if(List<&2, Nat>, fits, v => db.n.sub(r, bs), v => r), db.if(List<&2, Nat>, fits, w => db.n.add(q, db.n.shl([1n], i), 0n), w => q))

# a divided by b (not 0)
def db.n.divmod(+a: List<&2, Nat>, +b: List<&2, Nat>) -> db.DM:
  +n = Nat.sub(db.n.bits(a), db.n.bits(b))
  db.n.dm.go(Nat.add(n, 1n), n, b, a, [])

def db.n.pow10(n: Nat) -> List<&2, Nat>:
  match n:
    case 0n:
      [1n]
    case 1n+p:
      db.n.mulk(db.n.pow10(p), 10n)

# Doubles
# -------

# (-1)^neg * m * 2^(e - 4000): m 53 bits, or [] (a zero)
type db.D is Data:
  db.D{+neg: Bool, +m: List<&2, Nat>, +e: Nat}

def db.zero() -> db.D:
  db.D{False{}, [], 0n}

def db.carry(+neg: Bool, +q: List<&2, Nat>, +e: Nat) -> db.D:
  db.if(db.D, Nat.is_eq(db.n.bits(q), 54n), v => db.D{neg, db.qr.q(db.n.divk(q, 2n)), Nat.add(e, 1n)}, v => db.D{neg, q, e})

# (q2: 54 bits, the last the first one dropped; a later one set, sticky)
def db.round.at(+neg: Bool, d: db.SR, +e: Nat, +st: Bool) -> db.D:
  match d:
    case db.SR{+q2, +st2}:
      +q = db.qr.q(db.n.divk(q2, 2n))
      +up = Nat.is_eq(Nat.mod(db.n.low(q2), 2n), 1n) && (st2 || st || Nat.is_eq(Nat.mod(db.n.low(q), 2n), 1n))
      db.carry(neg, Bool.pick(List<&2, Nat>, up, db.n.addk(q, 1n), q), e)

# (-1)^neg * m * 2^(e - 4000), and something more below m's last bit when
# st: the Double nearest it, ties to even
def db.round(+neg: Bool, +m: List<&2, Nat>, +e: Nat, +st: Bool) -> db.D:
  +l = db.n.bits(m)
  db.if(db.D, Nat.is_eq(l, 0n), v => db.D{neg, [], 0n}, v =>
  db.if(db.D, Nat.is_le(l, 53n), w => db.D{neg, db.n.shl(m, Nat.sub(53n, l)), Nat.sub(e, Nat.sub(53n, l))}, w =>
    db.round.at(neg, db.n.shr(m, Nat.sub(l, 54n)), Nat.add(e, Nat.sub(l, 53n)), st)))

# a Nat (below 2^48), as fromIntegral makes it
def db.nat(+n: Nat) -> db.D:
  db.round(False{}, db.n.of(n), 4000n, False{})

# m = hi * 2^32 + lo, times 2^(e - 4000) (a constant's bits)
def db.parts(+neg: Bool, +hi: Nat, +lo: Nat, +e: Nat) -> db.D:
  db.round(neg, db.n.add(db.n.shl(db.n.of(hi), 32n), db.n.of(lo), 0n), e, False{})

# pi: 0x400921FB54442D18
def db.pi() -> db.D:
  db.parts(False{}, 1647099n, 1413754136n, 3949n)

# a quotient of big naturals times powers of two, rounded (the quotient's
# 56 bits past b's and a remainder enough to round it rightly)
def db.quot.at(+neg: Bool, d: db.DM, +e: Nat) -> db.D:
  match d:
    case db.DM{+q, +r}:
      db.round(neg, q, e, Bool.not(db.n.is0(r)))

def db.quot(+neg: Bool, +a: List<&2, Nat>, +ea: Nat, +b: List<&2, Nat>, +eb: Nat) -> db.D:
  +s = Nat.add(db.n.bits(b), 56n)
  db.quot.at(neg, db.n.divmod(db.n.shl(a, s), b), Nat.sub(Nat.sub(Nat.add(ea, 4000n), s), eb))

# n / 10^k, the Double nearest it (a literal's: 0.66 is db.dec(66, 2))
def db.dec(+n: Nat, +k: Nat) -> db.D:
  db.if(db.D, Nat.is_eq(n, 0n), v => db.zero(), v => db.quot(False{}, db.n.of(n), 4000n, db.n.pow10(k), 4000n))

def db.same(+a: Bool, +b: Bool) -> Bool:
  (a && b) || (Bool.not(a) && Bool.not(b))

def db.neg(x: db.D) -> db.D:
  match x:
    case db.D{n, m, e}:
      db.D{Bool.not(n), m, e}

def db.add.diff(+c: U32, +xn: Bool, +a: List<&2, Nat>, +yn: Bool, +b: List<&2, Nat>, +e: Nat) -> db.D:
  db.if(db.D, U32.is_eq(c, 1), v => db.zero(), v =>
  db.if(db.D, U32.is_eq(c, 2), w => db.round(xn, db.n.sub(a, b), e, False{}), w => db.round(yn, db.n.sub(b, a), e, False{})))

def db.add.nz(+xn: Bool, +xm: List<&2, Nat>, +xe: Nat, +yn: Bool, +ym: List<&2, Nat>, +ye: Nat) -> db.D:
  +e = Bool.pick(Nat, Nat.is_lt(xe, ye), xe, ye)
  +a = db.n.shl(xm, Nat.sub(xe, e))
  +b = db.n.shl(ym, Nat.sub(ye, e))
  db.if(db.D, db.same(xn, yn), v => db.round(xn, db.n.add(a, b, 0n), e, False{}), v => db.add.diff(db.n.cmp(a, b), xn, a, yn, b, e))

# x + y (a zero sum of two numbers is +0; of -0 and -0, -0)
def db.add(x: db.D, y: db.D) -> db.D:
  match x y:
    case db.D{+xn, +xm, +xe} db.D{+yn, +ym, +ye}:
      db.if(db.D, db.n.is0(xm), v => db.if(db.D, db.n.is0(ym), w => db.D{xn && yn, [], 0n}, w => db.D{yn, ym, ye}), v =>
      db.if(db.D, db.n.is0(ym), w => db.D{xn, xm, xe}, w => db.add.nz(xn, xm, xe, yn, ym, ye)))

def db.sub(x: db.D, y: db.D) -> db.D:
  db.add(x, db.neg(y))

def db.mul(x: db.D, y: db.D) -> db.D:
  match x y:
    case db.D{+xn, +xm, +xe} db.D{+yn, +ym, +ye}:
      +n = Bool.not(db.same(xn, yn))
      db.if(db.D, db.n.is0(xm) || db.n.is0(ym), v => db.D{n, [], 0n}, v => db.round(n, db.n.mul(xm, ym), Nat.sub(Nat.add(xe, ye), 4000n), False{}))

# x / y, y not 0
def db.div(x: db.D, y: db.D) -> db.D:
  match x y:
    case db.D{+xn, +xm, +xe} db.D{+yn, +ym, +ye}:
      +n = Bool.not(db.same(xn, yn))
      db.if(db.D, db.n.is0(xm), v => db.D{n, [], 0n}, v => db.quot(n, xm, xe, ym, ye))

def db.below0(x: db.D) -> Bool:
  match x:
    case db.D{n, m, e}:
      n && Bool.not(db.n.is0(m))

# x < y
def db.lt(x: db.D, y: db.D) -> Bool:
  db.below0(db.sub(x, y))

# Haskell's max: y when x <= y
def db.max(+x: db.D, +y: db.D) -> db.D:
  Bool.pick(db.D, db.lt(y, x), x, y)

# cos and sin
# -----------

# |x| in fixed point at 2^-200 (floored)
def db.fix(x: db.D) -> List<&2, Nat>:
  match x:
    case db.D{n, +m, +e}:
      db.if(List<&2, Nat>, Nat.is_ge(Nat.add(e, 200n), 4000n), v => db.n.shl(m, Nat.sub(Nat.add(e, 200n), 4000n)), v => db.sr.q(db.n.shr(m, Nat.sub(4000n, Nat.add(e, 200n)))))

# the terms added and the terms taken away
type db.PN is Data:
  db.PN{+pos: List<&2, Nat>, +neg: List<&2, Nat>}

# each term the last times x^2 / (j (j+1)), signs alternating, until one
# is 0
def db.series(f: Nat, +x2: List<&2, Nat>, +t: List<&2, Nat>, +j: Nat, +sub: Bool, +pos: List<&2, Nat>, +neg: List<&2, Nat>) -> db.PN:
  match f:
    case 0n:
      db.PN{pos, neg}
    case 1n+g:
      +t2 = db.qr.q(db.n.divk(db.sr.q(db.n.shr(db.n.mul(t, x2), 200n)), Nat.mul(j, Nat.add(j, 1n))))
      db.if(db.PN, db.n.is0(t2), v => db.PN{pos, neg}, v =>
        db.series(g, x2, t2, Nat.add(j, 2n), Bool.not(sub), Bool.pick(List<&2, Nat>, sub, pos, db.n.add(pos, t2, 0n)), Bool.pick(List<&2, Nat>, sub, db.n.add(neg, t2, 0n), neg)))

# the sum, the Double nearest it (flipped when neg)
def db.of.pn(d: db.PN, +neg: Bool) -> db.D:
  match d:
    case db.PN{+p, +n}:
      db.if(db.D, U32.is_eq(db.n.cmp(p, n), 0), v => db.round(Bool.not(neg), db.n.sub(n, p), 3800n, False{}), v => db.round(neg, db.n.sub(p, n), 3800n, False{}))

def db.sq(+a: List<&2, Nat>) -> List<&2, Nat>:
  db.sr.q(db.n.shr(db.n.mul(a, a), 200n))

def db.zero.neg(x: db.D) -> Bool:
  match x:
    case db.D{n, m, e}:
      n && db.n.is0(m)

def db.cos(+x: db.D) -> db.D:
  +one = db.n.shl([1n], 200n)
  db.of.pn(db.series(200n, db.sq(db.fix(x)), one, 1n, True{}, one, []), False{})

def db.sin(+x: db.D) -> db.D:
  +a = db.fix(x)
  db.of.pn(db.series(200n, db.sq(a), a, 2n, True{}, a, []), db.below0(x) || db.zero.neg(x))

# Read
# ----

# a number's text so far: its sign, its digits as one natural, how many
# came after the point, and its exponent's sign and digits
type db.Rd is Data:
  db.Rd{+neg: Bool, +m: List<&2, Nat>, +frac: Nat, +dot: Bool, +ex: Bool, +eneg: Bool, +ev: Nat}

def db.read.ch(+c: U32, r: db.Rd) -> db.Rd:
  match r:
    case db.Rd{+neg, +m, +frac, +dot, +ex, +eneg, +ev}:
      +d = U32.to_nat((c - 48 : U32))
      db.if(db.Rd, U32.is_eq(c, 45), v => db.Rd{neg || Bool.not(ex), m, frac, dot, ex, eneg || ex, ev}, v =>
      db.if(db.Rd, U32.is_eq(c, 46), w => db.Rd{neg, m, frac, True{}, ex, eneg, ev}, w =>
      db.if(db.Rd, U32.is_eq(c, 101) || U32.is_eq(c, 69), z => db.Rd{neg, m, frac, dot, True{}, eneg, ev}, z =>
      db.if(db.Rd, Bool.not(U32.is_ge(c, 48) && U32.is_le(c, 57)), y => db.Rd{neg, m, frac, dot, ex, eneg, ev}, y =>
      db.if(db.Rd, ex, x => db.Rd{neg, m, frac, dot, ex, eneg, Nat.add(Nat.mul(ev, 10n), d)}, x =>
        db.Rd{neg, db.n.addk(db.n.mulk(m, 10n), d), Nat.add(frac, Bool.pick(Nat, dot, 1n, 0n)), dot, ex, eneg, ev})))))

def db.read.go(s: String, +r: db.Rd) -> db.Rd:
  match s:
    case SNil{}:
      r
    case SCon{Chr{+c}, t}:
      db.read.go(t, db.read.ch(c, r))

# m * 10^(ev - frac), or over 10^(frac - ev)
def db.read.at(r: db.Rd) -> db.D:
  match r:
    case db.Rd{+neg, +m, +frac, dot, ex, +eneg, +ev}:
      db.if(db.D, db.n.is0(m), v => db.D{neg, [], 0n}, v =>
      db.if(db.D, Bool.not(eneg) && Nat.is_ge(ev, frac), w => db.round(neg, db.n.mul(m, db.n.pow10(Nat.sub(ev, frac))), 4000n, False{}), w =>
        db.quot(neg, m, 4000n, db.n.pow10(Bool.pick(Nat, eneg, Nat.add(ev, frac), Nat.sub(frac, ev))), 4000n)))

# a number's text (JSON's, Haskell's show: 2.3333333333333335, 1.0e-2,
# -0.25), the Double nearest it, as read makes it
def db.read(+s: String) -> db.D:
  db.read.at(db.read.go(s, db.Rd{False{}, [], 0n, False{}, False{}, False{}, 0n}))

# Written
# -------

# floatToDigits 10 x (x > 0): the shortest digits that read back as x,
# and where the point goes: k + 1000 (x = 0.d1d2... * 10^k)
type db.Dg is Data:
  db.Dg{+ds: List<&2, Nat>, +k: Nat}

# (r < s * 10: the digit, and what is left)
type db.QD is Data:
  db.QD{+d: Nat, +r: List<&2, Nat>}

def db.qdig(f: Nat, +r: List<&2, Nat>, +s: List<&2, Nat>, +d: Nat) -> db.QD:
  match f:
    case 0n:
      db.QD{d, r}
    case 1n+g:
      db.if(db.QD, U32.is_eq(db.n.cmp(r, s), 0), v => db.QD{d, r}, v => db.qdig(g, db.n.sub(r, s), s, Nat.add(d, 1n)))

# where the digits stand: done, or a remainder to go on from (the digits
# so far, the last first)
type db.St is Data:
  db.Done{+ds: List<&2, Nat>}
  db.More{+r: List<&2, Nat>, +acc: List<&2, Nat>}

# (GHC's gen, one digit: the last when the remainder is within the bounds
# below or above, the nearer of the two when within both)
def db.gen.at(q: db.QD, +sn: List<&2, Nat>, +up: List<&2, Nat>, +dn: List<&2, Nat>, +acc: List<&2, Nat>) -> db.St:
  match q:
    case db.QD{+d, +r}:
      +lo = U32.is_eq(db.n.cmp(r, dn), 0)
      +hi = U32.is_eq(db.n.cmp(db.n.add(r, up, 0n), sn), 2)
      db.if(db.St, lo && Bool.not(hi), v => db.Done{List.reverse(&2, Nat, d <> acc)}, v =>
      db.if(db.St, hi && Bool.not(lo), w => db.Done{List.reverse(&2, Nat, Nat.add(d, 1n) <> acc)}, w =>
      db.if(db.St, lo && hi, z => db.Done{List.reverse(&2, Nat, Bool.pick(Nat, U32.is_eq(db.n.cmp(db.n.mulk(r, 2n), sn), 0), d, Nat.add(d, 1n)) <> acc)}, z =>
        db.More{r, d <> acc})))

def db.gen(f: Nat, st: db.St, +sn: List<&2, Nat>, +up: List<&2, Nat>, +dn: List<&2, Nat>) -> List<&2, Nat>:
  match f st:
    case k db.Done{+ds}:
      ds
    case 0n db.More{r, acc}:
      List.reverse(&2, Nat, acc)
    case 1n+g db.More{+r, +acc}:
      +up2 = db.n.mulk(up, 10n)
      +dn2 = db.n.mulk(dn, 10n)
      db.gen(g, db.gen.at(db.qdig(11n, db.n.mulk(r, 10n), sn, 0n), sn, up2, dn2, acc), sn, up2, dn2)

# whether 10^k (k + 1000 as K) is past (r + mUp) / s
def db.k.ok(+K: Nat, +rup: List<&2, Nat>, +s: List<&2, Nat>) -> Bool:
  db.if(Bool, Nat.is_ge(K, 1000n), v => Bool.not(U32.is_eq(db.n.cmp(rup, db.n.mul(db.n.pow10(Nat.sub(K, 1000n)), s)), 2)), v =>
    Bool.not(U32.is_eq(db.n.cmp(db.n.mul(db.n.pow10(Nat.sub(1000n, K)), rup), s), 2)))

# (fixup: from a k not past the least one, up to it)
def db.k.fix(f: Nat, +K: Nat, +rup: List<&2, Nat>, +s: List<&2, Nat>) -> Nat:
  match f:
    case 0n:
      K
    case 1n+g:
      db.if(Nat, db.k.ok(K, rup, s), v => K, v => db.k.fix(g, Nat.add(K, 1n), rup, s))

# a k not past the least: log10 2 = 0.30103, less 2 for its rounding
def db.k.guess(+e: Nat) -> Nat:
  db.if(Nat, Nat.is_ge(Nat.add(e, 52n), 4000n), v => Nat.sub(Nat.add(1000n, Nat.div(Nat.mul(Nat.sub(Nat.add(e, 52n), 4000n), 30103n), 100000n)), 2n), v =>
    Nat.sub(Nat.sub(1000n, Nat.div(Nat.add(Nat.mul(Nat.sub(4000n, Nat.add(e, 52n)), 30103n), 99999n), 100000n)), 2n))

def db.digits.at(+K: Nat, +r: List<&2, Nat>, +s: List<&2, Nat>, +up: List<&2, Nat>, +dn: List<&2, Nat>) -> db.Dg:
  +bk = db.n.pow10(Nat.sub(1000n, K))
  db.Dg{db.if(List<&2, Nat>, Nat.is_ge(K, 1000n), v => db.gen(40n, db.More{r, []}, db.n.mul(s, db.n.pow10(Nat.sub(K, 1000n))), up, dn), v =>
    db.gen(40n, db.More{db.n.mul(r, bk), []}, s, db.n.mul(up, bk), db.n.mul(dn, bk))), K}

def db.digits.rs(+e: Nat, +r: List<&2, Nat>, +s: List<&2, Nat>, +up: List<&2, Nat>, +dn: List<&2, Nat>) -> db.Dg:
  db.digits.at(db.k.fix(40n, db.k.guess(e), db.n.add(r, up, 0n), s), r, s, up, dn)

# (r, s, mUp, mDn as Burger and Dybvig set them; m is 2^52 at an exponent's
# edge, where the Double below is nearer)
def db.digits(+m: List<&2, Nat>, +e: Nat) -> db.Dg:
  +edge = U32.is_eq(db.n.cmp(m, db.n.shl([1n], 52n)), 1)
  db.if(db.Dg, Nat.is_ge(e, 4000n), v =>
    db.if(db.Dg, edge, w => db.digits.rs(e, db.n.shl(m, Nat.sub(e, 3998n)), [4n], db.n.shl([1n], Nat.sub(e, 3999n)), db.n.shl([1n], Nat.sub(e, 4000n))), w =>
      db.digits.rs(e, db.n.shl(m, Nat.sub(e, 3999n)), [2n], db.n.shl([1n], Nat.sub(e, 4000n)), db.n.shl([1n], Nat.sub(e, 4000n)))), v =>
    db.if(db.Dg, edge, w => db.digits.rs(e, db.n.shl(m, 2n), db.n.shl([1n], Nat.sub(4002n, e)), [2n], [1n]), w =>
      db.digits.rs(e, db.n.shl(m, 1n), db.n.shl([1n], Nat.sub(4001n, e)), [1n], [1n])))

# roundTo 10 n ds: a carry out, and the n digits
type db.RT is Data:
  db.RT{+c: Nat, +ds: List<&2, Nat>}

def db.reps(n: Nat, +acc: List<&2, Nat>) -> List<&2, Nat>:
  match n:
    case 0n:
      acc
    case 1n+p:
      db.reps(p, 0n <> acc)

def db.all0(xs: List<&2, Nat>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case Con{+x, t}:
      Nat.is_eq(x, 0n) && db.all0(t)

def db.rt.up(+i: Nat, r: db.RT) -> db.RT:
  match r:
    case db.RT{+c, +ds}:
      +j = Nat.add(i, c)
      Bool.pick(db.RT, Nat.is_eq(j, 10n), db.RT{1n, 0n <> ds}, db.RT{0n, j <> ds})

# (GHC's f: half rounds to even, when it is exactly half)
def db.rt(n: Nat, +ev: Bool, xs: List<&2, Nat>) -> db.RT:
  match n xs:
    case k Nil{}:
      db.RT{0n, db.reps(k, [])}
    case 0n Con{+x, t}:
      db.RT{Bool.pick(Nat, Nat.is_eq(x, 5n) && ev && db.all0(t), 0n, Bool.pick(Nat, Nat.is_ge(x, 5n), 1n, 0n)), []}
    case 1n+p Con{+x, t}:
      db.rt.up(x, db.rt(p, Nat.is_eq(Nat.mod(x, 2n), 0n), t))

def db.round.to.at(r: db.RT) -> db.RT:
  match r:
    case db.RT{+c, +ds}:
      Bool.pick(db.RT, Nat.is_eq(c, 0n), db.RT{0n, ds}, db.RT{1n, 1n <> ds})

def db.round.to(+n: Nat, +ds: List<&2, Nat>) -> db.RT:
  db.round.to.at(db.rt(n, True{}, ds))

def db.dstr(ds: List<&2, Nat>, +acc: String) -> String:
  match ds:
    case Nil{}:
      acc
    case Con{+d, t}:
      db.dstr(t, acc ++ Nat.show(d))

def db.take(n: Nat, xs: List<&2, Nat>) -> List<&2, Nat>:
  match n xs:
    case 0n x:
      []
    case 1n+p Nil{}:
      []
    case 1n+p Con{+x, t}:
      x <> db.take(p, t)

def db.drop(n: Nat, xs: List<&2, Nat>) -> List<&2, Nat>:
  match n xs:
    case 0n x:
      x
    case 1n+p Nil{}:
      []
    case 1n+p Con{x, t}:
      db.drop(p, t)

def db.point(+rs: List<&2, Nat>) -> String:
  Bool.pick(String, db.n.is0(rs), "", "." ++ db.dstr(rs, ""))

# (e >= 0: the digits rounded at d past the point, split there)
def db.ff.pos(+e: Nat, r: db.RT) -> String:
  match r:
    case db.RT{+c, +xs}:
      +ls = db.take(Nat.add(e, c), xs)
      Bool.pick(String, db.n.is0(ls), "0", db.dstr(ls, "")) ++ db.point(db.drop(Nat.add(e, c), xs))

def db.ff.neg.at(ds: List<&2, Nat>) -> String:
  match ds:
    case Nil{}:
      "0"
    case Con{+d, t}:
      Nat.show(d) ++ db.point(t)

# (e < 0: zeros before the digits)
def db.ff.neg(r: db.RT) -> String:
  match r:
    case db.RT{+c, +xs}:
      db.ff.neg.at(Bool.pick(List<&2, Nat>, Nat.is_gt(c, 0n), xs, 0n <> xs))

def db.ff(+dec: Nat, g: db.Dg) -> String:
  match g:
    case db.Dg{+ds, +K}:
      db.if(String, Nat.is_ge(K, 1000n), v => db.ff.pos(Nat.sub(K, 1000n), db.round.to(Nat.add(dec, Nat.sub(K, 1000n)), ds)), v =>
        db.ff.neg(db.round.to(dec, db.reps(Nat.sub(1000n, K), ds))))

# showFFloat (Just dec) x ""
def db.fixed(+dec: Nat, x: db.D) -> String:
  match x:
    case db.D{+n, +m, +e}:
      Bool.pick(String, n, "-", "") ++ db.ff(dec, db.if(db.Dg, db.n.is0(m), v => db.Dg{[0n], 1000n}, v => db.digits(m, e)))

# A Double's bits, to check it by: m's high 21 bits, its low 32, and the
# exponent (m * 2^E)
def db.n.at(xs: List<&2, Nat>, +i: Nat) -> Nat:
  db.n.low(db.drop(i, xs))

def db.show(x: db.D) -> String:
  match x:
    case db.D{+n, +m, +e}:
      Bool.pick(String, n, "-", "") ++ Nat.show(Nat.add(db.n.at(m, 2n), Nat.mul(db.n.at(m, 3n), 65536n))) ++ " " ++ Nat.show(Nat.add(db.n.at(m, 0n), Nat.mul(db.n.at(m, 1n), 65536n))) ++ " "
        ++ Bool.pick(String, db.n.is0(m), "0", Bool.pick(String, Nat.is_ge(e, 4000n), Nat.show(Nat.sub(e, 4000n)), "-" ++ Nat.show(Nat.sub(4000n, e))))
