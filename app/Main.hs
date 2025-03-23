import Lexer
import Parser
import Eval
import System.IO
import System.Environment

main :: IO ()
main = do
    args <- getArgs
    case args of
        [fileName] -> do
            contents <- readFile fileName
            let tree = parse $ alexScanTokens contents
            print tree
            print $ eval tree
        _ -> putStrLn "Usage: runhaskell Main.hs <input-file>"