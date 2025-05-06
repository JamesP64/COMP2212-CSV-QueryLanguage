module Eval
  ( eval
  , sanitizeOutput
  ) where

import Data.Char (isSpace)
import Data.List (dropWhileEnd, intercalate, nub, sortOn, transpose)
import Data.Ord (Down(..))
import Parser
import System.IO.Unsafe (unsafePerformIO)

trim :: String -> String
trim = (dropWhile isSpace) . (dropWhileEnd isSpace)

internalTrue :: String
internalTrue = "InternalTrue!"

internalFalse :: String
internalFalse = "InternalFalse!"

split :: Char -> String -> [String]
split separator str =
  case break (== separator) str of
    (bf, []) -> [trim bf]
    (bf, _:af) -> (trim bf) : split separator af

parseCsvFile :: Char -> String -> IO [[String]]
parseCsvFile delimiter fileName = do
  contents <- readFile fileName
  return $ map (split delimiter) (lines contents)

boolToString :: Bool -> String
boolToString bool =
  if bool
    then internalTrue
    else internalFalse

parseNumber :: Number -> String
parseNumber (IntNum i) = show i
parseNumber (FloatNum f) = show f

parsePrimary :: Primary -> [String] -> String
parsePrimary (PrimaryNumber num) variables = parseNumber num
parsePrimary (PrimaryColumnVar columnVar) variables =
  parseColumnVar columnVar variables
parsePrimary (PrimaryFnCall fnCall) variables = error "TODO! - Fn Call"
parsePrimary (PrimaryParen expr) variables = parseExpr expr variables
parsePrimary (PrimaryIf (IfExpr exprCond exprThen exprElse)) variables =
  if compCond == internalTrue
    then compThen
    else compElse
  where
    compCond = parseExpr exprCond variables
    compThen = parseExpr exprThen variables
    compElse = parseExpr exprElse variables
parsePrimary (PrimaryString str) variables = str

parseCompExpr :: CompExpr -> [String] -> String
parseCompExpr (CompSingle primary) variables = parsePrimary primary variables
parseCompExpr (CompBinary lhs EqualsOp rhs) variables =
  boolToString (computedLhs == computedRhs)
  where
    computedLhs = parseCompExpr lhs variables
    computedRhs = parsePrimary rhs variables
parseCompExpr (CompBinary lhs NEqualsOp rhs) variables =
  boolToString (computedLhs /= computedRhs)
  where
    computedLhs = parseCompExpr lhs variables
    computedRhs = parsePrimary rhs variables

parseExpr :: Expr -> [String] -> String
parseExpr (OrExpr lhs rhs) variables =
  boolToString ((computedLhs == internalTrue) || (computedRhs == internalTrue))
  where
    computedLhs = parseExpr lhs variables
    computedRhs = parseExpr rhs variables
parseExpr (AndExpr lhs rhs) variables =
  boolToString ((computedLhs == internalTrue) && (computedRhs == internalTrue))
  where
    computedLhs = parseExpr lhs variables
    computedRhs = parseExpr rhs variables
parseExpr (CompExpr compExpr) variables = parseCompExpr compExpr variables

parseColumnVar :: ColumnVar -> [String] -> String
parseColumnVar (ColumnVar columnVar) variables = variables !! (columnVar - 1)

parseColumn :: Column -> [String] -> [String]
parseColumn (ColumnSingle columnVar) variables =
  [parseColumnVar columnVar variables]
parseColumn (ColumnRange (Range (ColumnVar fst) (ColumnVarRef (ColumnVar snd)))) variables =
  drop (fst - 1) (take snd variables)
parseColumn (ColumnRange (Range (ColumnVar fst) ColumnWildcard)) variables =
  drop (fst - 1) variables

parseSource :: Source -> [[String]]
parseSource (SourceIdentifier (Identifier identifier)) =
  unsafePerformIO $ parseCsvFile ',' (identifier ++ ".csv")
parseSource (SourceQuery query) = eval query

parseRootSource :: Maybe Source -> Maybe [[String]] -> [[String]]
parseRootSource (Just source) _ = parseSource source
parseRootSource _ (Just content) = content
parseRootSource _ _ = error "Empty source"

-- is it supposed to be this intensive? also should add support for multiple rightTables/sources
parseJoin ::
     [[String]] -> [[String]] -> (([String]) -> Bool) -> JoinType -> [[String]]
parseJoin leftTable rightTable evalExpr joinTy =
  case joinTy of
    InnerJoin -> [l ++ r | (l, r) <- matches]
    LeftJoin ->
      concat
        [ if null [r | (l', r) <- matches, l' == l]
          then [l ++ emptyR]
          else [l ++ r | (l', r) <- matches, l' == l]
        | l <- leftTable
        ]
    RightJoin ->
      concat
        [ if null [l | (l, r') <- matches, r' == r]
          then [emptyL ++ r]
          else [l ++ r | (l, r') <- matches, r' == r]
        | r <- rightTable
        ]
    FullJoin ->
      let leftMatches = nub $ map fst matches
          rightMatches = nub $ map snd matches
       in [l ++ r | (l, r) <- matches]
            ++ [l ++ emptyR | l <- leftTable, l `notElem` leftMatches]
            ++ [emptyL ++ r | r <- rightTable, r `notElem` rightMatches]
  where
    emptyL = replicate (length (head leftTable)) ""
    emptyR = replicate (length (head rightTable)) ""
    matches = [(l, r) | l <- leftTable, r <- rightTable, evalExpr (l ++ r)]

parseCommand :: Command -> Maybe [[String]] -> [[String]]
parseCommand (CommandCombine (Combine source sources Chain)) pippedContent =
  [concat r | r <- transpose parsedSources]
  where
    rootSource = parseRootSource source pippedContent
    parsedSources = [rootSource] ++ (map parseSource sources)
parseCommand (CommandCombine (Combine source sources Product)) pippedContent =
  [a ++ b | a <- rootSource, b <- concat parsedSources]
  where
    rootSource = parseRootSource source pippedContent
    parsedSources = map parseSource sources
parseCommand (CommandCombine (Combine source [otherSource] (JoinOn expr joinType))) pippedContent =
  parseJoin rootSource otherData exprEval joinType
  where
    rootSource = parseRootSource source pippedContent
    otherData = parseSource otherSource
    exprEval = (\row -> parseExpr expr row == internalTrue)
parseCommand (CommandFilter (Filter source expr)) pippedContent =
  filter determine (parseRootSource source pippedContent)
  where
    determine :: [String] -> Bool
    determine variables = (parseExpr expr variables) == internalTrue
parseCommand (CommandExtract (Extract source columnOrExpr)) pippedContent =
  perLine (parseRootSource source pippedContent)
  where
    parse :: ColumnOrExpr -> [String] -> [String]
    parse (ColumnExpr expr) variables = [parseExpr expr variables]
    parse (ColumnRef column) variables = parseColumn column variables
    perLine :: [[String]] -> [[String]]
    perLine [] = []
    perLine (variables:rest) =
      concatMap (\co -> parse co variables) columnOrExpr : perLine rest
parseCommand (CommandSort (DescSort source (ColumnVar idx))) pippedContent =
  sortOn (!! (idx - 1)) content
  where
    content = parseRootSource source pippedContent
parseCommand (CommandSort (AscSort source (ColumnVar idx))) pippedContent =
  sortOn (Down . (!! (idx - 1))) content
  where
    content = parseRootSource source pippedContent
parseCommand (CommandLimit (Limit source num)) pippedContent =
  take num (parseRootSource source pippedContent)

eval :: Query -> [[String]]
eval query =
  case unpipe query of
    [] -> []
    (c:cs) -> foldl process (parseCommand c Nothing) cs
  where
    process :: [[String]] -> Command -> [[String]]
    process acc next = parseCommand next (Just acc)
    unpipe :: Query -> [Command]
    unpipe (QuerySingle c) = [c]
    unpipe (QueryPipe c (Pipe q)) = c : unpipe q

sanitizeOutput :: [[String]] -> String
sanitizeOutput [] = ""
sanitizeOutput [row] = intercalate "," row
sanitizeOutput (row:rest) =
  ((intercalate "," row) ++ "\n") ++ (sanitizeOutput rest)
