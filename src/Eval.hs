module Eval (eval) where

import Parser

split :: Char -> String -> [String]
split separator str = case break (== separator) str of
    (bf, []) -> [bf]
    (bf, _:af) -> bf : split separator af


parseCsvFile :: Char -> String -> IO [[String]]
parseCsvFile delimiter fileName = do
    contents <- readFile fileName
    return $ map (split delimiter) (lines contents)

eval :: Query -> [[String]]
eval (QuerySingle command) = []
eval (QueryPipe command (Pipe pipeQuery)) = []