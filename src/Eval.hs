module Eval (eval) where

import Parser
import System.IO.Unsafe (unsafePerformIO)
import Debug.Trace

split :: Char -> String -> [String]
split separator str = case break (== separator) str of
    (bf, []) -> [bf]
    (bf, _:af) -> bf : split separator af


parseCsvFile :: Char -> String -> IO [[String]]
parseCsvFile delimiter fileName = do
    contents <- readFile fileName
    return $ map (split delimiter) (lines contents)

boolToString :: Bool -> String
boolToString = show

parseNumber :: Number -> String
parseNumber (IntNum i) = show i
parseNumber (FloatNum f) = show f

parsePrimary :: Primary -> [String] -> String
parsePrimary (PrimaryNumber num) variables = parseNumber num
parsePrimary (PrimaryColumnVar columnVar) variables = parseColumnVar columnVar variables
parsePrimary (PrimaryFnCall fnCall) variables = error "TODO! - Fn Call"
parsePrimary (PrimaryParen expr) variables = parseExpr expr variables
parsePrimary (PrimaryIf ifStmt) variables = error "TODO! - If"
parsePrimary (PrimaryString str) variables = str

parseCompExpr :: CompExpr -> [String] -> String
parseCompExpr (CompSingle primary) variables = parsePrimary primary variables
parseCompExpr (CompBinary lhs EqualsOp rhs) variables = boolToString (computedLhs == computedRhs)
    where
        computedLhs = parseCompExpr lhs variables
        computedRhs = parsePrimary rhs variables
parseCompExpr (CompBinary lhs NEqualsOp rhs) variables = boolToString (computedLhs /= computedRhs)
    where
        computedLhs = parseCompExpr lhs variables
        computedRhs = parsePrimary rhs variables

parseExpr :: Expr -> [String] -> String
parseExpr (OrExpr lhs rhs) variables = boolToString ((computedLhs == "True") || (computedRhs == "True"))
    where
        computedLhs = parseExpr lhs variables
        computedRhs = parseExpr rhs variables
parseExpr (AndExpr lhs rhs) variables = boolToString ((computedLhs == "True") && (computedRhs == "True"))
    where
        computedLhs = parseExpr lhs variables
        computedRhs = parseExpr rhs variables
parseExpr (CompExpr compExpr) variables = parseCompExpr compExpr variables

parseColumnVar :: ColumnVar -> [String] -> String
parseColumnVar (ColumnVar columnVar) variables = variables !! (columnVar - 1)

parseColumn :: Column -> [String] -> [String]
parseColumn (ColumnSingle columnVar) variables = [parseColumnVar columnVar variables]
parseColumn (ColumnRange (Range fst snd)) variables = error "TODO! - Range"

parseSource :: Maybe Source -> Maybe [[String]] -> [[String]]
parseSource (Just (SourceIdentifier (Identifier identifier))) _ = unsafePerformIO $ parseCsvFile ',' (identifier++".csv")
parseSource (Just (SourceQuery query)) _ = eval query
parseSource _ (Just content) = content
parseSource _ _ = error "Empty source"

parseCommand :: Command -> Maybe [[String]] -> [[String]]
parseCommand (CommandCombine (Combine source sources ty)) pippedContent = error "TODO! - Combine"
parseCommand (CommandFilter (Filter source expr)) pippedContent = filter determine (parseSource source pippedContent)
    where
        determine :: [String] -> Bool
        determine variables = (parseExpr expr variables) == "True"
parseCommand (CommandExtract (Extract source columnOrExpr)) pippedContent = perLine (parseSource source pippedContent)
    where
        parse :: ColumnOrExpr -> [String] -> [String]
        parse (ColumnExpr expr) variables = [parseExpr expr variables]
        parse (ColumnRef column) variables = parseColumn column variables

        perLine :: [[String]] -> [[String]]
        perLine [] = []
        perLine (variables : rest) = concatMap (\co -> parse co variables) columnOrExpr : perLine rest
parseCommand (CommandSort _) pippedContent = error "TODO! - Sort"

eval :: Query -> [[String]]
eval query = case unpipe query of
  [] -> []
  (c:cs) -> foldl process (parseCommand c Nothing) cs
  where
    process :: [[String]] -> Command -> [[String]]
    process acc next = parseCommand next (Just acc)
    
    unpipe :: Query -> [Command]
    unpipe (QuerySingle c) = [c]
    unpipe (QueryPipe c (Pipe q)) = c : unpipe q