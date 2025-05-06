import Eval
import Lexer
import Parser
import System.Environment

main :: IO ()
main = do
  args <- getArgs
  case args of
    [fileName] -> do
      contents <- readFile fileName
      let tree = parse $ alexScanTokens contents
      putStrLn $ sanitizeOutput $ eval tree
    _ -> putStrLn "stack exec -- coursework <input>"
