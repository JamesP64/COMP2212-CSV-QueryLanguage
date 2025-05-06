{
module Parser where
import Lexer
}

%name parse
%tokentype { Token }
%error { parseError }
%token 
    INT                    { TokenInt $$ }
    FLOAT                  { TokenFloat $$ }
    IDENT                  { TokenIdentifier $$ }
    STRING                 { TokenString $$ }
    "|"                    { TokenPipe }
    "COMBINE"              { TokenCombine }
    "WITH"                 { TokenWith }
    "CHAIN"                { TokenChain }
    "PRODUCT"              { TokenProduct }
    "FILTER"               { TokenFilter }
    "WHERE"                { TokenWhere }
    "EXTRACT"              { TokenExtract }
    "COLUMNS"              { TokenColumns }
    "SORT"                 { TokenSort }
    "BY"                   { TokenBy }
    "DESC"                 { TokenDescending }
    "ASC"                  { TokenAscending }
    "LIMIT"                { TokenLimit }
    "TO"                   { TokenTo }
    "IF"                   { TokenIf }
    "THEN"                 { TokenThen }
    "ELSE"                 { TokenElse }
    "ON"                   { TokenOn }
    "JOIN"                 { TokenJoin }
    "INNER"                { TokenInner }
    "FULL"                 { TokenFull }
    "LEFT"                 { TokenLeft }
    "RIGHT"                { TokenRight }
    ".csv"                 { TokenCSV }
    "("                    { TokenOpenBracket }
    ")"                    { TokenClosedBracket }
    ","                    { TokenComma }
    "$"                    { TokenDollar }
    "*"                    { TokenStar }
    ".."                   { TokenDots }
    "||"                   { TokenOR }
    "&&"                   { TokenAND }
    "=="                   { TokenEquals }
    "!="                   { TokenNEquals }
    "."                    { TokenDot }

%right "IF" "THEN" "ELSE"
%right UPLUS
%right UMINUS

%left "||" 
%left "&&"  

%nonassoc "==" "!="

%right "CHAIN" "PRODUCT" 
%right "ON"
%%

Query  : Command                   { QuerySingle $1 }
       | Command Pipe              { QueryPipe $1 $2 }

Pipe   : "|" Query               { Pipe $2 }

ColumnVar : "$" INT { ColumnVar $2 }


Command : Combine                  { CommandCombine $1 }
        |  Filter                   { CommandFilter $1 }
        |  Extract                  { CommandExtract $1 }
        |  Sort                     { CommandSort $1 }
        |  Limit                    { CommandLimit $1 }

Combine  : "COMBINE" Source "WITH" Sources { Combine (Just $2) $4 Chain }
         | "COMBINE" "WITH" Sources { Combine Nothing $3 Chain }

         | "COMBINE" Source "PRODUCT" "JOIN" Sources { Combine (Just $2) $5 Product }
         | "COMBINE" "PRODUCT" "JOIN" Sources { Combine Nothing $4 Product }

         | "COMBINE" Source JoinType Source "ON" Expr { Combine (Just $2) [$4] (JoinOn $6 $3) }
         | "COMBINE" JoinType Source "ON" Expr { Combine Nothing [$3] (JoinOn $5 $2) }

JoinType : "INNER" "JOIN" { InnerJoin }
         | "FULL" "JOIN" { FullJoin }
         | "LEFT" "JOIN" { LeftJoin }
         | "RIGHT" "JOIN" { RightJoin }

Filter   : "FILTER" Source "WHERE" Expr { Filter (Just $2) $4 }
         | "FILTER" "WHERE" Expr { Filter Nothing $3 }

Extract  : "EXTRACT" Source "COLUMNS" Columns { Extract (Just $2) $4 }
         | "EXTRACT" "COLUMNS" Columns { Extract Nothing $3 }

Sort     : "SORT" Source "BY" ColumnVar "DESC" { DescSort (Just $2) $4 }
         | "SORT" Source "BY" ColumnVar "ASC" { AscSort (Just $2) $4 }
         | "SORT" "BY" ColumnVar "DESC" { DescSort Nothing $3 }
         | "SORT" "BY" ColumnVar "ASC" { AscSort Nothing $3 }

Limit    : "LIMIT" Source "TO" INT  { Limit (Just $2) $4 }
         | "LIMIT" "TO" INT  { Limit Nothing $3 }


Source   : Identifier ".csv"  { SourceIdentifier $1 }
         | "(" Query ")"      { SourceQuery $2 }

Sources  : Source              { [$1] }
         | Source "," Sources  { $1 : $3 }


Column     : ColumnVar { ColumnSingle $1 }
           | Range { ColumnRange $1 }



ColumnVarWithStar : "*"       { ColumnWildcard }
                  | ColumnVar { ColumnVarRef $1 }

Range : ColumnVar ".." ColumnVarWithStar { Range $1 $3 }




ColumnOrExpr : Expr   { ColumnExpr $1 }
             | Column { ColumnRef $1 }

Columns : ColumnOrExpr                { [$1] }
        | ColumnOrExpr "," Columns    { $1 : $3 }




Expr     : OrExpr { $1 }

OrExpr   : AndExpr            { $1 }   
         | OrExpr "||" AndExpr { OrExpr $1 $3 }  

AndExpr  : CompExpr           { CompExpr $1 }   
         | AndExpr "&&" CompExpr { AndExpr $1 (CompExpr $3) }  

CompOp : "==" { EqualsOp }
       | "!=" { NEqualsOp }

CompExpr : Primary                   { CompSingle $1 }
         | CompExpr CompOp Primary    { CompBinary $1 $2 $3 }

Primary : Number       { PrimaryNumber $1 }
        | ColumnVar    { PrimaryColumnVar $1 }
        | FnCall       { PrimaryFnCall $1 }
        | "(" Expr ")" { PrimaryParen $2 }
        | IfStmt       { PrimaryIf $1 }
        | STRING       { PrimaryString $1 }



IfStmt : "IF" Expr "THEN" Expr "ELSE" Expr { IfExpr $2 $4 $6 }

FnCall : Identifier "(" Args ")" { FunctionCall $1 $3 }



Args : { [] } 
     | Expr { [$1] }  
     | Expr "," Args { $1 : $3 } 



Identifier : IDENT { Identifier $1 }

Number : INT    { IntNum $1 }
       | FLOAT  { FloatNum $1 }



{
parseError :: [Token] -> a
parseError err = error ("Parse error: " ++ (show err))
data Query
    = QuerySingle Command
    | QueryPipe Command Pipe
    deriving (Show, Eq)

data Pipe = Pipe Query
    deriving (Show, Eq)

data Command
    = CommandCombine Combine
    | CommandFilter Filter
    | CommandExtract Extract
    | CommandSort Sort
    | CommandLimit Limit
    deriving (Show, Eq)

data JoinType = LeftJoin | RightJoin | InnerJoin | FullJoin deriving (Show, Eq)

data CombineType = Chain | Product | JoinOn Expr JoinType deriving (Show, Eq)

data Combine = Combine (Maybe Source) [Source] CombineType
    deriving (Show, Eq)

data Filter = Filter (Maybe Source) Expr
    deriving (Show, Eq)

data Extract = Extract (Maybe Source) [ColumnOrExpr]
    deriving (Show, Eq)

data Sort
    = DescSort (Maybe Source) ColumnVar
    | AscSort (Maybe Source) ColumnVar
    deriving (Show, Eq)

data Limit = Limit (Maybe Source) Int
    deriving (Show, Eq)

data Source
    = SourceIdentifier Identifier
    | SourceQuery Query
    deriving (Show, Eq)

data ColumnVar = ColumnVar Int
    deriving (Show, Eq)

data Column
    = ColumnSingle ColumnVar
    | ColumnRange Range
    deriving (Show, Eq)

data ColumnVarWithStar
    = ColumnWildcard
    | ColumnVarRef ColumnVar
    deriving (Show, Eq)

data Range = Range ColumnVar ColumnVarWithStar
    deriving (Show, Eq)

data ColumnOrExpr
    = ColumnExpr Expr
    | ColumnRef Column
    deriving (Show, Eq)

data Expr
    = OrExpr Expr Expr
    | AndExpr Expr Expr
    | CompExpr CompExpr
    deriving (Show, Eq)

data CompExpr
    = CompSingle Primary
    | CompBinary CompExpr CompOp Primary
    deriving (Show, Eq)

data CompOp
    = EqualsOp
    | NEqualsOp
    deriving (Show, Eq)

data Primary
    = PrimaryNumber Number
    | PrimaryColumnVar ColumnVar
    | PrimaryFnCall FnCall
    | PrimaryParen Expr
    | PrimaryIf IfStmt
    | PrimaryString String
    deriving (Show, Eq)

data IfStmt = IfExpr Expr Expr Expr
    deriving (Show, Eq)

data FnCall = FunctionCall Identifier [Expr]
    deriving (Show, Eq)

type Args = [Expr]

data Identifier = Identifier String
    deriving (Show, Eq)

data Number
    = IntNum Int
    | FloatNum Float
    deriving (Show, Eq)

}