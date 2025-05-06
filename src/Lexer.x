{
module Lexer where
}

%wrapper "basic"
$digit = 0-9
$alpha = [a-zA-Z]
@IDENT = [a-zA-Z][a-zA-Z0-9]*
FLOAT  = [0-9]+ "." [0-9]+
@STRING = \" [^\"]* \"

tokens :-
$white+                   ;
"--".*                    ;
$digit+                   { \s -> TokenInt (read s) }
FLOAT                     { \s -> TokenFloat (read s) }
@STRING                   { \s -> TokenString (init (tail s)) }
\|                        { \s -> TokenPipe }
"COMBINE"                 { \s -> TokenCombine }
"WITH"                    { \s -> TokenWith }
"CHAIN"                   { \s -> TokenChain }
"PRODUCT"                 { \s -> TokenProduct }
"FILTER"                  { \s -> TokenFilter }
"WHERE"                   { \s -> TokenWhere }
"EXTRACT"                 { \s -> TokenExtract }
"COLUMNS"                 { \s -> TokenColumns }
"SORT"                    { \s -> TokenSort }
"BY"                      { \s -> TokenBy }
"DESC"                    { \s -> TokenDescending }
"ASC"                     { \s -> TokenAscending }
"LIMIT"                   { \s -> TokenLimit }
"TO"                      { \s -> TokenTo }
"IF"                      { \s -> TokenIf }
"THEN"                    { \s -> TokenThen }
"ELSE"                    { \s -> TokenElse }
"ON"                      { \s -> TokenOn }
"JOIN"                    { \s -> TokenJoin }
"INNER"                   { \s -> TokenInner }
"FULL"                    { \s -> TokenFull }
"LEFT"                    { \s -> TokenLeft }
"RIGHT"                   { \s -> TokenRight }
".csv"                    { \s -> TokenCSV }
$alpha+                   { \s -> TokenIdentifier s }
"("                       { \s -> TokenOpenBracket}
")"                       { \s -> TokenClosedBracket}
\,                        { \s -> TokenComma }
\$                        { \s -> TokenDollar }
\*                        { \s -> TokenStar }
".."                      { \s -> TokenDots }
"||"                      { \s -> TokenOR }
"&&"                      { \s -> TokenAND }
"=="                      { \s -> TokenEquals }
"!="                      { \s -> TokenNEquals }
\.                        { \s -> TokenDot}
.                         { \s -> error $ "Unexpected character: " ++ s }

{
data Token =
    TokenInt Int            |
    TokenFloat Float        |
    TokenString String      |
    TokenPipe               |
    TokenCombine            |
    TokenWith               |
    TokenChain              |
    TokenProduct            |
    TokenFilter             |
    TokenWhere              |
    TokenExtract            |
    TokenColumns            |
    TokenSort               | 
    TokenBy                 | 
    TokenDescending         | 
    TokenAscending          |
    TokenLimit              |
    TokenTo                 |
    TokenCSV                |
    TokenIdentifier String  |
    TokenOpenBracket        | 
    TokenClosedBracket      |
    TokenComma              | 
    TokenDollar             | 
    TokenStar               |
    TokenDots               |
    TokenOR                 |
    TokenAND                |
    TokenEquals             |
    TokenNEquals            |
    TokenIf                 |
    TokenThen               |
    TokenElse               |
    TokenOn                 |
    TokenJoin               |
    TokenInner              |
    TokenFull               |
    TokenLeft               |
    TokenRight              |
    TokenDot
    deriving(Eq,Show)
}



