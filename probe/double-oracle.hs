-- probe/Double.bend and probe/double.expected, from GHC's own Double:
-- + - * / over a grid of numbers (a chart's, and edges: pi, 2^52, 2^53-1,
-- a next-after-one, tiny cos values), showFFloat at 0 to 3 decimals (the
-- grid's results, and the halfway cases roundTo takes to even), cos and
-- sin where a pie's slices begin and end (and 120 angles across
-- [-pi/2, 3pi/2]), and literals read (0.66: the nearest Double).
--
-- cos and sin are held to the Double nearest the true value (a Taylor
-- series in rationals, rounded once by fromRational), which glibc's (GHC's
-- here, V8's in Chrome) misses now and then by an ulp, where the true value
-- lies a hair past halfway: the generator says where on stderr.
--
--   runghc probe/double-oracle.hs     (writes both, in probe/)
module Main (main) where

import Data.Bits (shiftR, (.&.))
import Data.List (intercalate)
import Numeric (showFFloat)
import System.IO (hPutStrLn, stderr)

-- a Double as Bend writes it: db.parts(neg, hi, lo, E + 4000)
lit :: Double -> String
lit x
  | x == 0 = if isNegativeZero x then "db.neg(db.zero())" else "db.zero()"
  | otherwise =
      let (m, e) = decodeFloat (abs x)
      in "db.parts(" ++ (if x < 0 then "True{}" else "False{}") ++ ", " ++ show (m `shiftR` 32) ++ "n, "
           ++ show (m .&. 0xffffffff) ++ "n, " ++ show (e + 4000) ++ "n)"

-- what db.show writes: m's high bits, its low 32, E
bits :: Double -> String
bits x
  | x == 0 = (if isNegativeZero x then "-" else "") ++ "0 0 0"
  | otherwise =
      let (m, e) = decodeFloat (abs x)
      in (if x < 0 then "-" else "") ++ show (m `shiftR` 32) ++ " " ++ show (m .&. 0xffffffff) ++ " " ++ show e

grid :: [Double]
grid = [60, 580, 40, 330, 0.66, 0.5, 2, 14, pi, pi / 2, 1 / 3, 0.1, 123.456
       , 6.123233995736766e-17, 1e10, -2.25, 520 / 7, 2 ^ (52 :: Int), 2 ^ (53 :: Int) - 1, 1.0000000000000002]

halves :: [Double]
halves = [0.25, 0.35, 2.5, 3.5, 1.005, 0.125, 0.375, 0.05, 0, -0.0, 1e-3, 123456.785, 9.96, 0.995, 99.995, 0.5, 1.5, 1e-5, 5e-3, 1e22, 330, 23.45, 186.6666666666667]

-- a pie's angles as pieChart makes them
angles :: [Int] -> [Double]
angles counts = scanl (\from n -> from + 2 * pi * fromIntegral n / fromIntegral (sum counts)) 0 counts

pies :: [[Int]]
pies = [[1, 1], [1, 2, 3], [5, 7, 11, 13], [1, 2, 3, 4, 5, 6], [3, 997], [1, 1, 1], [2, 2, 2, 2], [17, 4, 9, 30, 1, 1]]

sweep :: [Double]
sweep = [-pi / 2 + 2 * pi * fromIntegral i / 119 | i <- [0 .. 119 :: Int]]

-- cos and sin of a Double, the Double nearest the true value (the series'
-- remainder past 60 terms is below 2^-300 for |x| < 5)
series :: Rational -> Rational -> Integer -> Rational
series x2 t0 j0 = go (60 :: Int) t0 j0 t0
 where
  go 0 _ _ acc = acc
  go n t j acc = let t' = negate t * x2 / fromIntegral (j * (j + 1)) in go (n - 1) t' (j + 2) (acc + t')

trueCos, trueSin :: Double -> Double
trueCos x = fromRational (series (toRational x ^ (2 :: Int)) 1 1)
trueSin x = fromRational (series (toRational x ^ (2 :: Int)) (toRational x) 2)

data Case = Case String String String  -- name, Bend expression (a String), expected

cases :: [Case]
cases =
  [ Case (o ++ " " ++ show i ++ " " ++ show j) ("db.show(db." ++ o ++ "(" ++ lit x ++ ", " ++ lit y ++ "))") (bits (f x y))
  | (i, x) <- zip [0 :: Int ..] grid, (j, y) <- zip [0 :: Int ..] grid
  , (o, f) <- [("add", (+)), ("sub", (-)), ("mul", (*)), ("div", (/))] ]
  ++
  [ Case ("fixed " ++ show d ++ " " ++ o ++ " " ++ show i ++ " " ++ show j) ("db.fixed(" ++ show d ++ "n, db." ++ o ++ "(" ++ lit x ++ ", " ++ lit y ++ "))") (showFFloat (Just d) (f x y) "")
  | (i, x) <- zip [0 :: Int ..] grid, (j, y) <- zip [0 :: Int ..] grid
  , (o, f) <- [("add", (+)), ("div", (/))], d <- [2], f x y >= 0, f x y < 1e15 ]
  ++
  [ Case ("fixed " ++ show d ++ " " ++ show x) ("db.fixed(" ++ show d ++ "n, " ++ lit x ++ ")") (showFFloat (Just d) x "")
  | x <- halves, d <- [0, 1, 2, 3] ]
  ++
  [ Case (fn ++ " pie " ++ show k ++ " " ++ show a) ("db.show(db." ++ fn ++ "(db.sub(" ++ lit a ++ ", db.div(db.pi(), db.nat(2n)))))") (bits (f (a - pi / 2)))
  | (k, p) <- zip [0 :: Int ..] pies, a <- angles p, (fn, f) <- [("cos", trueCos), ("sin", trueSin)] ]
  ++
  [ Case ("coord pie " ++ show k ++ " " ++ show a) ("db.fixed(2n, db.add(db.nat(100n), db.mul(db.nat(92n), db.cos(db.sub(" ++ lit a ++ ", db.div(db.pi(), db.nat(2n)))))))")
      (showFFloat (Just 2) (100 + 92 * trueCos (a - pi / 2)) "")
  | (k, p) <- zip [0 :: Int ..] pies, a <- angles p ]
  ++
  [ Case (fn ++ " " ++ show a) ("db.show(db." ++ fn ++ "(" ++ lit a ++ "))") (bits (f a))
  | a <- sweep, (fn, f) <- [("cos", trueCos), ("sin", trueSin)] ]
  ++
  [ Case ("dec " ++ show n ++ "e-" ++ show k) ("db.show(db.dec(" ++ show n ++ "n, " ++ show k ++ "n))") (bits (fromRational (fromIntegral n / 10 ^ k)))
  | (n, k) <- [(66, 2), (1, 1), (5, 1), (14, 0), (123456, 3), (1, 17), (612323399, 25), (3, 1), (999999999, 9), (4294967295, 10)] :: [(Integer, Int)] ]
  ++
  [ Case ("read " ++ t) ("db.show(db.read(" ++ bendString t ++ "))") (bits (read t))
  | t <- ["2.3333333333333335", "0", "0.0", "-0.0", "1.5", "-0.25", "1.0e-2", "6.123233995736766e-17", "123456789012345678901234567890"
         , "1e22", "0.1", "3.14159", "2.5E3", "7", "1.7976931348623157e308", "2.2250738585072014e-308", "0.30000000000000004", "4.35", "1.2e+3"] ]
  ++
  [ Case ("nat " ++ show n) ("db.show(db.nat(" ++ show n ++ "n))") (bits (fromIntegral n))
  | n <- [0, 1, 2, 7, 520, 65535, 65536, 4294967295] :: [Integer] ]
  ++
  [ Case ("lt " ++ show i ++ " " ++ show j) ("pd.bool(db.lt(" ++ lit x ++ ", " ++ lit y ++ "))") (if x < y then "1" else "0")
  | (i, x) <- zip [0 :: Int ..] (take 8 grid), (j, y) <- zip [0 :: Int ..] (take 8 grid) ]

bendString :: String -> String
bendString s = "\"" ++ concatMap esc s ++ "\""
 where esc '"' = "\\\""
       esc '\\' = "\\\\"
       esc c = [c]

main :: IO ()
main = do
  mapM_ (\(fn, a, g, t) -> hPutStrLn stderr ("glibc's " ++ fn ++ " " ++ show a ++ " = " ++ bits g ++ ", nearest " ++ bits t))
    [ (fn, a, f a, t a) | a <- sweep ++ [b - pi / 2 | p <- pies, b <- angles p]
    , (fn, f, t) <- [("cos", cos, trueCos), ("sin", sin, trueSin)], f a /= t a ]
  writeFile "probe/double.expected" (unlines [n ++ ": " ++ e | Case n _ e <- cases])
  writeFile "probe/Double.bend" $ unlines $
    [ "import Base"
    , "import ../Double.bend as D"
    , ""
    , "# Double.bend against GHC's Double: each line a case's name and what it"
    , "# comes to (db.show's bits, or showFFloat's text), as"
    , "# probe/double.expected has GHC's. Written by probe/double-oracle.hs;"
    , "# `bend probe/Double.bend` prints the lines, the flake compares them."
    , ""
    , "def pd.bool(b: Bool) -> String:"
    , "  match b:"
    , "    case True{}:"
    , "      \"1\""
    , "    case False{}:"
    , "      \"0\""
    , ""
    , "def pd.lines(xs: List<&2, String>, +acc: String) -> String:"
    , "  match xs:"
    , "    case Nil{}:"
    , "      acc"
    , "    case Con{+x, t}:"
    , "      pd.lines(t, acc ++ x ++ \"\\n\")"
    , ""
    , "def pd.groups(xss: List<&2, List<&2, String>>, +acc: String) -> String:"
    , "  match xss:"
    , "    case Nil{}:"
    , "      acc"
    , "    case Con{xs, t}:"
    , "      pd.groups(t, pd.lines(xs, acc))"
    , ""
    , "# (in groups of 50: a list literal is a nest of cells, and a long one"
    , "# nests past a small stack's depth as JavaScript is parsed)"
    ]
    ++ concat [ [ "def pd.c" ++ show k ++ "() -> List<&2, String>:"
                , "  [" ++ intercalate ",\n   " [bendString (n ++ ": ") ++ " ++ " ++ replaceDb ex | Case n ex _ <- g] ++ "]"
                , "" ]
              | (k, g) <- zip [0 :: Int ..] groups ]
    ++
    [ "def report() -> String:"
    , "  pd.groups([" ++ intercalate ", " ["pd.c" ++ show k ++ "()" | k <- [0 .. length groups - 1]] ++ "], \"\")"
    , ""
    , "def main() -> IO(Unit):"
    , "  do IO<Unit>:"
    , "    IO.print(report())"
    ]
 where
  groups = chunks cases
  chunks [] = []
  chunks xs = let (a, b) = splitAt 50 xs in a : chunks b
  -- the probe imports the module as D
  replaceDb = go
  go ('d':'b':'.':r) = "D.db." ++ go r
  go (c:r) = c : go r
  go [] = []
