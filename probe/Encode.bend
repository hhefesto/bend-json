import Base
import ../Json.bend as J

# js.aeson: what aeson 2's encode writes of the value it decodes from a
# text (Data.Aeson.Encoding.Builder.scientific on the Scientific aeson's
# parser makes: coefficient, the digits written; exponent, the written one
# less the fraction's length; Data.Scientific's Generic text past 0..1024;
# objects as KeyMap's Map has them, by key, the last of a repeated key).
# Each case: the text read, then the text aeson writes; prints "same" or
# the difference.

def cases() -> List<&2, String>:
  ["1.50", "1.5",
   "1E+30", "1000000000000000000000000000000",
   "15e2", "1500",
   "1500", "1500",
   "0.0", "0.0",
   "0", "0",
   "-0", "0",
   "-0.0", "0.0",
   "1e-8", "1.0e-8",
   "0.015", "1.5e-2",
   "0.15", "0.15",
   "12345678.9", "1.23456789e7",
   "1234567.8", "1234567.8",
   "1.0", "1.0",
   "2.5e-1", "0.25",
   "-1388.2130084863541", "-1388.2130084863541",
   "1e1024", "1" ++ String.repeat("0", 1024n),
   "1e1025", "1.0e1025",
   "120e-1", "12.0",
   "0.001e3", "1",
   "100e-2", "1.0",
   "-5e-324", "-5.0e-324",
   "{\"b\":1,\"a\":[2,{\"z\":null,\"y\":true}],\"a\":3}", "{\"a\":3,\"b\":1}",
   "{\"b\":{\"d\":1.10,\"c\":\"x\\ny\"},\"a\":[1,2.0]}", "{\"a\":[1,2.0],\"b\":{\"c\":\"x\\ny\",\"d\":1.1}}"]

def check(xs: List<&2, String>) -> String:
  match xs:
    case Con{+t, Con{+want, rest}}:
      +got = J.js.aeson(Maybe.default(&2, J.js.Json, J.js.parse(t), J.js.Null{}))
      Bool.pick(String, String.eq(got, want), "same " ++ t, "DIFFERENT " ++ t ++ ": wrote " ++ got ++ ", aeson writes " ++ want) ++ "\n" ++ check(rest)
    case _:
      ""

def main() -> IO(Unit):
  IO.print(check(cases()))
