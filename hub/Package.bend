# bend-json on the Bend hub: every module of it, so that an import of any
# one (hhefesto-json@VERSION/FILE.bend) finds it: Json.bend (JSON values,
# written as aeson writes them and read back), Codec.bend (shapes: a type's
# codec as aeson's generic instances make it, and aeson's words for a body
# that is not what a reader wants), Real.bend (a time as the Double Haskell
# writes), Double.bend (GHC's Double: + - * /, cos, sin, showFFloat, read),
# Aeson.bend (a body read as aeson 2.2 reads it, with its words when it
# does not read), Int.bend (aeson's Int and Int64) and Doc.bend (a JSON
# document as written: number texts and member order kept); the laws in
# PROPOSED.bend, proved in PROOF.bend. (Shape.bend imports bend-time, so it
# is on GitHub only.)
#
# The README, tests and probes: https://github.com/hhefesto/bend-json.
# Checked with Bend 2.0.39 and 2.0.40.
import Base
import ./Aeson.bend as Aeson
import ./Codec.bend as Codec
import ./Doc.bend as Doc
import ./Double.bend as Double
import ./Int.bend as Int
import ./Json.bend as Json
import ./PROOF.bend as PROOF
import ./PROPOSED.bend as PROPOSED
import ./Real.bend as Real
