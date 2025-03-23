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
    ">"                    { TokenMoreThan }
    "<"                    { TokenLessThan }
    ">="                   { TokenMoreThanOrEqual }
    "<="                   { TokenLessThanOrEqual }
    "+"                    { TokenAdd }
    "-"                    { TokenMinus }
    "/"                    { TokenDiv }
    "%"                    { TokenPercent }
    "IF"                   { TokenIf }
    "THEN"                 { TokenThen }
    "ELSE"                 { TokenElse }
    "."                    { TokenDot }

%right "IF" "THEN" "ELSE"
%right UPLUS
%right UMINUS

%left "||" 
%left "&&"  

%nonassoc "==" "!=" ">" "<" ">=" "<=" 

%left "+" "-"  
%left "*" "/" "%" 

%right "CHAIN" "PRODUCT" 
%%

Query  : Command                   { QuerySingle $1 }
       | Command Pipe              { QueryPipe $1 $2 }

Pipe   : "|" Query               { Pipe $2 }

ColumnVar : "$" INT { ColumnVar $2 }


Command : Combine                  { CommandCombine $1 }
        |  Filter                   { CommandFilter $1 }
        |  Extract                  { CommandExtract $1 }
        |  Sort                     { CommandSort $1 }

Combine  : "COMBINE" Source "WITH" Sources CombineTypeOpt { Combine $2 $4 $5 }

CombineTypeOpt : "CHAIN"   { Chain }
              | "PRODUCT" { Product }
              |           { Chain }

Filter   : "FILTER" Source "WHERE" Expr { Filter $2 $4 }

Extract  : "EXTRACT" Source "COLUMNS" Columns { Extract $2 $4 }

Sort     : "SORT" Source "BY" ColumnVar "DESC" { DescSort $2 $4 }
         | "SORT" Source "BY" ColumnVar "ASC" { AscSort $2 $4 }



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
       | ">"  { GreaterThanOp }
       | "<"  { LessThanOp }
       | ">=" { GreaterThanOreEqualOp }
       | "<=" { LessThanOrEqualOp }

CompExpr : AddExpr                   { CompSingle $1 }
         | CompExpr CompOp AddExpr    { CompBinary $1 $2 $3 }



AddExpr : Term                { AddSingle $1 }
        | AddExpr "+" Term    { AddBinary $1 AddOp $3 }
        | AddExpr "-" Term    { AddBinary $1 SubOp $3 }

Term : Factor                { TermSingle $1 }
     | Term "*" Factor       { TermBinary $1 MulOp $3 }
     | Term "/" Factor       { TermBinary $1 DivOp $3 }
     | Term "%" Factor       { TermBinary $1 ModOp $3 }

Factor : Primary           { FactorPrimary $1 }
       | "+" Factor  %prec UPLUS  { FactorUnary Plus $2 }
       | "-" Factor  %prec UMINUS { FactorUnary Minus $2 }

Primary : Number       { PrimaryNumber $1 }
        | ColumnVar    { PrimaryColumnVar $1 }
        | FnCall       { PrimaryFnCall $1 }
        | "(" Expr ")" { PrimaryParen $2 }
        | IfStmt       { PrimaryIf $1 }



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
parseError _ = error "Parse error"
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
    deriving (Show, Eq)

data Combine = Combine Source [Source] CombineType
    deriving (Show, Eq)

data CombineType = Chain | Product
    deriving (Show, Eq)

data Filter = Filter Source Expr
    deriving (Show, Eq)

data Extract = Extract Source [ColumnOrExpr]
    deriving (Show, Eq)

data Sort
    = DescSort Source ColumnVar
    | AscSort Source ColumnVar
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
    = CompSingle AddExpr
    | CompBinary CompExpr CompOp AddExpr
    deriving (Show, Eq)

data CompOp
    = EqualsOp
    | NEqualsOp
    | GreaterThanOp
    | LessThanOp
    | GreaterThanOreEqualOp
    | LessThanOrEqualOp
    deriving (Show, Eq)

data AddExpr
    = AddSingle Term
    | AddBinary AddExpr AddOp Term
    deriving (Show, Eq)

data Term
    = TermSingle Factor
    | TermBinary Term TermOp Factor
    deriving (Show, Eq)

data Factor
    = FactorPrimary Primary
    | FactorUnary UnaryOp Factor
    deriving (Show, Eq)

data AddOp = AddOp | SubOp
    deriving (Show, Eq)

data TermOp = MulOp | DivOp | ModOp
    deriving (Show, Eq)

data UnaryOp = Plus | Minus
    deriving (Show, Eq)

data Primary
    = PrimaryNumber Number
    | PrimaryColumnVar ColumnVar
    | PrimaryFnCall FnCall
    | PrimaryParen Expr
    | PrimaryIf IfStmt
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