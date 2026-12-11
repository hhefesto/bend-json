# bend-json on the Bend hub: every module of it, so that an import of any
# one (hhefesto-json@VERSION/FILE.bend) finds it: Json.bend (JSON values,
# written as aeson writes them and read back), Codec.bend (shapes: a type's
# codec as aeson's generic instances make it, and aeson's words for a body
# that is not what a reader wants), Real.bend (a time as the Double Haskell
# writes), Double.bend (GHC's Double: + - * /, cos, sin, showFFloat, read);
# the laws in PROPOSED.bend, proved in PROOF.bend.
#
# The README, tests and probes: https://github.com/hhefesto/bend-json.
# Checked with Bend 2.0.39 and 2.0.40.
import Base
import ./Codec.bend as Codec
import ./Double.bend as Double
import ./Json.bend as Json
import ./PROOF.bend as PROOF
import ./PROPOSED.bend as PROPOSED
import ./Real.bend as Real
