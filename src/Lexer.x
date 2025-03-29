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
".csv"                    { \s -> TokenCSV }
$alpha+                    { \s -> TokenIdentifier s }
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
\>                        { \s -> TokenMoreThan }
\<                        { \s -> TokenLessThan }
">="                      { \s -> TokenMoreThanOrEqual }
"<="                      { \s -> TokenLessThanOrEqual }
\+                        { \s -> TokenAdd }
\-                        { \s -> TokenMinus }
"/"                       { \s -> TokenDiv }
"%"                       { \s -> TokenPercent }
"IF"                      { \s -> TokenIf }
"THEN"                    { \s -> TokenThen }
"ELSE"                    { \s -> TokenElse }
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
    TokenMoreThan           |
    TokenLessThan           |
    TokenMoreThanOrEqual    |
    TokenLessThanOrEqual    | 
    TokenAdd                |
    TokenMinus              |
    TokenDiv                |
    TokenPercent            |
    TokenIf                 |
    TokenThen               |
    TokenElse               |
    TokenDot
    deriving(Eq,Show)
}



