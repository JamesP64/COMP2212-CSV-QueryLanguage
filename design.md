# Language Idea

## **Language Features & Syntax**

### **1. Basic Structure**

```bash
COMMAND [SOURCE] ... [OPTIONS]
```

### **2. Key Commands**

| Verb      | Purpose                                                                 | Example                                                                 |
|-----------|-------------------------------------------------------------------------|-------------------------------------------------------------------------|
| `COMBINE` | Cartesian product or joins                                              | `COMBINE A.csv WITH B.csv PRODUCT`                                      |
| `FILTER`  | Keep rows matching conditions                                           | `FILTER A.csv WHERE $1 = $2`                                      |
| `EXTRACT` | Select/transform columns                                                | `EXTRACT A.csv COLUMNS $3, $1, int($2)2`                        |
| `SORT`    | Allows the sorting of columns                                           | `SORT A.csv BY $1 DESC`                                             |
| `PRAGMA`  | Set global settings such as delimiter? (maybe)                          | `PRAGMA delimiter = "."`                                                |

---

## **Examples Based On The Tasks**

### **Task 1: Cartesian Product**

```bash
COMBINE A.csv WITH B.csv PRODUCT
```

- **Output**: All combinations of rows from `A.csv` and `B.csv`, with columns ordered as `A_col1, B_col1, A_col2, B_col2`.

```bash
COMBINE A.csv WITH B.csv CHAIN
```

- **Output**: All combinations of rows from `A.csv` and `B.csv`, with columns ordered as `A_col1, A_col2, B_col1, B_col2`.

### **Task 2: Permutation & Drop**

Dropping may need re working. I don't like how it is right now. New command???? DROP?

```bash
FILTER A.csv WHERE $1 == $2 | EXTRACT COLUMNS $3, $1 | SORT BY $3
```

- **Output**: Columns `col3, col1` where `col1` matches `col2`, sorted by `col3`.

### **Task 3: Existence Check**

```bash
FILTER A.csv WHERE $2 != "" | EXTRACT COLUMNS $1, $2 | SORT BY $2
```

- **Output**: Rows where `col2` is non-empty, sorted.

### **Task 4: Constants**

```bash
EXTRACT A.csv COLUMNS $1, "foo", $1
```

- **Output**: `col1, "foo", col1`.

### **Task 5: Left Merge**

This could be improved :/ It requires you to imagine the output.

P and Q are both 4 columns.

```bash
COMBINE P.csv WITH Q.csv | EXTRACT COLUMNS
    IF $2 != "" THEN $2 ELSE $6,
    IF $2 != "" THEN $3 ELSE $7,
    IF $4 != "" THEN $4 ELSE $8
```

- **Output**: Merged rows where `col1` matches, preferring non-empty values from `P`.

---

## **BNF Grammar**

```bnf
<query>    ::= <command> [<pipe>]
<pipe>     ::= "|" <command>

<command>  ::= <combine> | <filter> | <extract> | <sort>
<combine>  ::= "COMBINE" [<source>] "WITH" <sources> ["CHAIN" | "PRODUCT"] // default to chain
<filter>   ::= "FILTER" [<source>] "WHERE" <expr>
<extract>  ::= "EXTRACT" [<source>] ["COLUMNS" <columns>] // no columns could select whole file and output.
<sort>     ::= "SORT" [<source>] BY <column_var> ["DESC" | "ASC"]

<source>   ::= <identifier> ".csv" | "(" <query> ")"
<sources>   ::= <source> ("," <source>)*

<column_var> ::= "$" <digit>
<column> ::= <column_var>
            | <range>

<column_var_with_star> = "*" | <column_var>
<range>        ::= <column_var> ".." <column_var_with_star>

<column_or_expr> ::= <expr> | <column>
<columns>  ::= <column_or_expr> ("," <column_or_expr>)*


<expr>     ::= <or-expr>
<or-expr>  ::= <and-expr> ("||" <and-expr>)*
<and-expr> ::= <comp-expr> ("&&" <comp-expr>)*


<comp-op> ::= "==" | "!=" | ">" | "<" | ">=" | "<="
<comp-expr>   ::= <add-expr> | <comp-expr> <comp-op> <add-expr>

<add-expr> ::= <term>
               | <add-expr> "+" <term>
               | <add-expr> "-" <term>
<term>       ::= <factor>
               | <term> "*" <factor>
               | <term> "/" <factor>
               | <term> "%" <factor>
<factor>     ::= <primary>
               | "+" <factor>
               | "-" <factor>
<primary>    ::= <number>
               | <column_var>
               | <fn_call>
               | "(" <expr> ")"
               | <if_stmt>

<if_stmt>    ::= "IF" <expression> "THEN" <expression> "ELSE" <expression>
<fn_call>    ::= <identifier> "(" <args> ")"

<args>  ::= ε | <expr> ("," <expr>)*

<identifier> ::= <letter> (<letter> | <digit>)*
<number>     ::= <digit>+ ("." <digit>+)?
<letter>     ::= "a" | "b" | ... | "z" | "A" | ... | "Z"
<digit>      ::= "0" | "1" | ... | "9"
```

### **More Code Examples**

```bash
# 1. Combine two CSVs (Cartesian product)
EXTRACT A.csv | COMBINE WITH B.csv PRODUCT

# 2. Filter rows where col1 matches col2, then extract cols 3 and 1
FILTER A.csv WHERE col1 = col2 | EXTRACT COLUMNS col3, col1

# 3. Merge two CSVs, overriding values from P with Q where P is empty
# P and Q both have 3 columns
COMBINE P.csv WITH Q.csv | EXTRACT COLUMNS
    IF col2 != "" THEN col2 ELSE col5, 
    IF col3 != "" THEN col3 ELSE col6
```

## **Flaws!**

Ambiguity between col names! Especially after combining sources!\
I feel like this is ok as it's CSV specifics. Not nessessary for this, and increase implementation as would have to take into account variables.

With the EXTRACT you have to write out all the column names, this is hard on long CSV files so the other commands could be useful but increases complexity slightly. But they may be very easy to implement once we get the core foundation of the program down.

Possible Solution:\
EXTRACT COLUMNS $1..\*\
EXTRACT COLUMNS $1..$3, int($4) \* 3, $5..\*

If this was implemented it should be low priority and if easy.
