# Compiler Design Laboratory Project Report

**Project Title:** Design and Implementation of the NOVA Language Compiler Using Flex and Bison  
**Course:** Compiler Design Laboratory  
**Implementation Language & Tools:** Flex, Bison, C (GCC)  
**Project Files:** `nova.l`, `nova.y`, `input.txt`, `output.txt`  
**Submitted By:** [Student Name]  
**Student ID:** [Student ID]  
**Submitted To:** [Course Instructor Name]  
**Date:** [Submission Date]

---

## Abstract

This report presents the design and implementation of a compiler for **NOVA**, a custom mini programming language developed using Flex for lexical analysis and Bison for LALR(1) syntax and semantic analysis in standard C (`gcc`). In accordance with laboratory guidelines, the compiler avoids Abstract Syntax Trees (ASTs), intermediate representations, dynamic memory allocation, and pointer-based data structures. Instead, it employs fixed-size arrays (`sym[26]`, `visited[26]`, and `vtype[26]`) for single-character variables (`a`–`z`) and executes expressions, single-layer conditionals, and single-layer loops directly within Bison semantic actions. Function definitions and calls are syntactically validated without execution, and Flex generates lexical construct notifications as well as total and per-keyword frequency statistics. The resulting grammar compiles with zero shift/reduce and zero reduce/reduce conflicts and passes all functional and error-handling test cases.

---

## 1. Introduction

A compiler translates programs written in a source language by performing lexical analysis, syntax analysis, semantic validation, and evaluation or code generation. The objective of this project is to design an original programming language—**NOVA**—with custom keywords and block delimiters, and to implement its lexical analyzer (`nova.l`) and parser (`nova.y`) strictly within the plain-C concepts covered in Laboratory 3 and Laboratory 4.

The key design goals are:
1. Define a clear, unambiguous custom syntax with dedicated keywords for program structure, declarations, output, conditionals, loops, and routines.
2. Perform lexical tokenization, comment filtering, construct detection, and keyword frequency counting in Flex.
3. Construct a conflict-free LALR(1) grammar in Bison with direct C evaluation for arithmetic/relational expressions, single-layer branching, and single-layer loops.
4. Enforce basic compile-time and runtime checks, including undeclared variable detection, redeclaration detection, and division/modulo-by-zero prevention.

---

# Part I: Language Design and Lexical Analysis (Flex)

## 2. Custom Language Design (NOVA)

NOVA adopts a telemetry-inspired syntax that replaces conventional C keywords and curly braces (`{ }`) with descriptive keywords and explicit `do ... end` block delimiters.

### 2.1 Keyword Mapping

Table 1 maps standard imperative constructs to their corresponding NOVA keywords.

| Standard Construct | NOVA Keyword(s) | Functional Role |
| :--- | :--- | :--- |
| `main() { ... }` | `ignite do ... end` | Root execution block of the program |
| Variable declaration | `flux` | Declares a single-character variable (`a`–`z`) |
| `int`, `float` | `i32`, `f32` | Integer and floating-point numeric types |
| `print` / `printf` | `transmit(...)` | Outputs a string literal or numeric expression |
| `if` | `detect` | Primary conditional branch |
| `else if` | `redetect` | Secondary conditional branch |
| `else` | `fallback` | Default conditional branch |
| `for` loop | `orbit ... in ...` | Counted range iteration (`start..end`) |
| `while` loop | `cruise` | Countdown iteration (`cruise var--`) |
| `function`, `return` | `routine`, `ret` | Routine definition and return statement |
| Block delimiters `{ }` | `do`, `end` | Opening and closing block delimiters |

### 2.2 Syntax Reference and Programming Guide

#### 2.2.1 Program Structure
A valid NOVA source file consists of zero or more `routine` definitions followed by a single `ignite do ... end` execution block:

```nova
routine ping() do
    transmit("Telemetry ping");
    ret;
end

ignite do
    // Executable statements
end
```

#### 2.2.2 Comments
Both single-line comments (`// ...`) and non-nested multi-line comments (`/* ... */`) are supported and discarded during lexical analysis.

#### 2.2.3 Variable Declarations and Assignments
Identifiers for variables are restricted to single lowercase letters (`a`–`z`). Each variable must be declared using `flux` with an explicit type (`i32` or `f32`) prior to use. An initial value is optional; uninitialized variables default to `0` (`0.0`).

```nova
flux a: i32 = 10;
flux r: f32;
r = 5.5 * 9.8;
```

#### 2.2.4 Output Statements
The `transmit` statement displays either a double-quoted string literal or the evaluated result of an arithmetic or relational expression:

```nova
transmit("Thrust (m * g):");
transmit(r);
transmit(a + b * 2);
```

#### 2.2.5 Arithmetic and Relational Expressions
NOVA supports binary arithmetic operators (`+`, `-`, `*`, `/`, `%`, `**` for exponentiation), unary negation (`-`), parenthesized subexpressions, and relational operators (`<`, `<=`, `>`, `>=`, `==`, `!=`), which evaluate to `1` (true) or `0` (false).

#### 2.2.6 Conditional Statements (`detect` / `redetect` / `fallback`)
Single-layer conditional branching is written using `detect`, optional `redetect`, and optional `fallback`, terminated by `end`:

```nova
detect a > 20 do
    transmit("Status: HIGH");
redetect a > 5 do
    transmit("Status: NOMINAL");
fallback do
    transmit("Status: LOW");
end
```

#### 2.2.7 Loop Statements (`orbit` and `cruise`)
Two single-layer loop constructs are provided, each executing a single `transmit` or basic arithmetic statement directly:

- **Counted Loop (`orbit`)**: Iterates an integer variable over an inclusive range `start..end`.
  ```nova
  orbit i in 1..3 do
      transmit(i);
  end

  flux s: i32 = 0;
  orbit j in 1..5 do
      s = s + j;
  end
  ```
- **Countdown Loop (`cruise`)**: Decrements a declared variable on each iteration while its value remains greater than zero.
  ```nova
  flux c: i32 = 3;
  cruise c-- do
      transmit("Hi");
  end
  ```

#### 2.2.8 Routines (`routine`) and Calls
Routines accept typed parameters (`var: type`) and an optional return type (`-> type`). Both routine definitions and routine calls are syntactically recognized and reported without execution:

```nova
routine calc_thrust(m: f32, a: f32) -> f32 do
    flux f: f32 = m * a;
    ret f;
end

// Inside ignite do ... end:
calc_thrust(m, g);
```

---

## 3. Lexical Analyzer Design (`nova.l`)

The lexical analyzer is implemented in `nova.l` using `%option noyywrap yylineno nounput noinput`. Line numbers are tracked automatically via `yylineno` for accurate diagnostic reporting.

### 3.1 Token Specification

Table 2 summarizes the token patterns and lexical actions defined in `nova.l`.

| Category | Token(s) | Regular Expression | Lexical Action |
| :--- | :--- | :--- | :--- |
| Comments | *(ignored)* | `"//".*`, `"/*"([^*]\|\*+[^*/])*\*+"/"` | Discard comment text |
| Keywords (15) | `IGNITE`, `DO`, `END`, `ROUTINE`, `RET`, `FLUX`, `T_I32`, `T_F32`, `DETECT`, `REDETECT`, `FALLBACK`, `ORBIT`, `IN`, `CRUISE`, `TRANSMIT` | Exact keyword literals | Increment `total_keywords` and `kw_count[i]`; return token |
| Multi-char Operators | `POW`, `RANGE`, `ARROW`, `DEC`, `LE`, `GE`, `EQ`, `NE` | `**`, `..`, `->`, `--`, `<=`, `>=`, `==`, `!=` | Return operator token |
| Floating-Point Literal | `FLOAT_NUM` | `[0-9]+\.[0-9]+` | `yylval.dval = atof(yytext)` |
| Integer Literal | `INT_NUM` | `[0-9]+` | `yylval.ival = atoi(yytext)` |
| String Literal | `STRING` | `\"[^\"\n]*\"` | Copy text (excluding quotes) into `yylval.str` via `for` loop |
| Variable Identifier | `VAR` | `[a-z]` | `yylval.ival = *yytext - 'a'` |
| Routine Identifier | `FUNC_ID` | `[a-zA-Z_][a-zA-Z0-9_]+` | Copy identifier into `yylval.str` via `for` loop |
| Single-char Delimiters | `'+'`, `'-'`, `'*'`, `'/'`, `'%'`, `'<'`, `'>'`, `'='`, `'('`, `')'`, `':'`, `';'`, `','` | `[-+*/%<>=():;,]` | Return `*yytext` |
| Whitespace | *(ignored)* | `[ \t\r\n]+` | Skip whitespace |
| Invalid Character | *(error)* | `.` | Print `[FLEX ERROR]` with line number |

### 3.2 Flex-Powered Detection and Keyword Statistics
In addition to tokenization, `nova.l` provides two reporting features:
1. **Construct Detection Notices**: Scanning `routine`, `detect`, `orbit`, or `cruise` immediately prints a diagnostic message with the source line number (e.g., `[FLEX] Orbit loop detected (line 59)`).
2. **Keyword Frequency Summary**: Two plain global variables—`int total_keywords` and `int kw_count[15]`—record the total number of keywords and the frequency of each individual keyword. After `yyparse()` completes, `print_lex_summary()` outputs the complete breakdown.

---

# Part II: Syntax Analysis, Grammar, and Semantic Evaluation (Bison)

## 4. Parser Architecture and Data Structures (`nova.y`)

The parser is implemented in `nova.y` using fixed-size C arrays and a value-only semantic value union:

```c
double sym[26];     /* Stores numeric values for variables a-z */
int visited[26];    /* Tracks declaration status: 0 = undeclared, 1 = declared */
int vtype[26];      /* Tracks data type: 0 = i32, 1 = f32 */
```

```yacc
%union {
    int ival;
    double dval;
    char str[100];
}
```

String literals and routine names are stored directly inside the fixed `char str[100]` buffer, eliminating any need for `malloc`, `strdup`, or pointer members.

### 4.1 Operator Precedence and Associativity

Table 3 lists the precedence levels declared in `nova.y`, ordered from lowest to highest.

| Level | Bison Directive | Operators | Associativity |
| :--- | :--- | :--- | :--- |
| 1 (Lowest) | `%left EQ NE` | `==`, `!=` | Left-to-right |
| 2 | `%left '<' '>' LE GE` | `<`, `>`, `<=`, `>=` | Left-to-right |
| 3 | `%left '+' '-'` | `+`, `-` | Left-to-right |
| 4 | `%left '*' '/' '%'` | `*`, `/`, `%` | Left-to-right |
| 5 | `%right UMINUS` | Unary `-` | Right-to-left |
| 6 (Highest) | `%right POW` | `**` | Right-to-left |

### 4.2 Context-Free Grammar (BNF)

```text
program        -> routine_list IGNITE DO stmt_list END

routine_list   -> ε | routine_list routine_def
routine_def    -> ROUTINE FUNC_ID '(' opt_params ')' opt_ret_type DO routine_body END
opt_params     -> ε | param_list
param_list     -> param | param_list ',' param
param          -> VAR ':' type_spec
opt_ret_type   -> ε | ARROW type_spec
routine_body   -> ε | routine_body routine_stmt

stmt_list      -> ε | stmt_list stmt
stmt           -> decl_stmt | assign_stmt | transmit_stmt
                | detect_stmt | orbit_stmt | cruise_stmt
                | func_call_stmt | error ';'

type_spec      -> T_I32 | T_F32
decl_stmt      -> FLUX VAR ':' type_spec ';'
                | FLUX VAR ':' type_spec '=' expr ';'
assign_stmt    -> VAR '=' expr ';'
transmit_stmt  -> TRANSMIT '(' STRING ')' ';'
                | TRANSMIT '(' expr ')' ';'

detect_stmt    -> DETECT expr DO <single_stmt> END
                | DETECT expr DO <single_stmt> FALLBACK DO <single_stmt> END
                | DETECT expr DO <single_stmt> REDETECT expr DO <single_stmt>
                  FALLBACK DO <single_stmt> END

orbit_stmt     -> ORBIT VAR IN expr RANGE expr DO <print_or_arith_stmt> END
cruise_stmt    -> CRUISE VAR DEC DO <print_or_arith_stmt> END
func_call_stmt -> FUNC_ID '(' opt_args ')' ';'

expr           -> INT_NUM | FLOAT_NUM | VAR | '(' expr ')'
                | '-' expr
                | expr (+ | - | * | / | % | **) expr
                | expr (< | > | <= | >= | == | !=) expr
```

---

## 5. Semantic Actions and Error Checking

All semantic actions execute directly in plain C during reduction:

1. **Declarations (`decl_stmt`)**: Verifies `visited[idx] == 0`. If already declared, prints a redeclaration error; otherwise marks `visited[idx] = 1`, stores `vtype[idx]`, and initializes `sym[idx]` (truncating to integer when `vtype[idx] == 0`).
2. **Assignments (`assign_stmt`)**: Verifies `visited[idx] == 1`. If undeclared, prints an error; otherwise updates `sym[idx]`.
3. **Expression Evaluation (`expr`)**: Computes arithmetic operations directly in C (`pow($1, $3)` from `<math.h>` for `**`) and relational comparisons as `1.0` or `0.0`. Reads verify `visited[idx]`, and `/` and `%` check for a zero divisor prior to evaluation.
4. **Conditionals (`detect_stmt`)**: Evaluates single-layer `detect`, `redetect`, and `fallback` branches using standard C `if / else if / else` statements inside the grammar action.
5. **Loops (`orbit_stmt`, `cruise_stmt`)**: Executes single-layer `orbit` ranges using a C `for` loop and `cruise` countdowns using a C `while ((int)sym[$2] > 0)` loop directly inside the rule action.
6. **Routines (`routine_def`, `func_call_stmt`)**: Routine bodies use syntax-only productions (`routine_stmt`, `r_expr`) with empty actions so parsing a routine never alters `sym[26]` or `visited[26]`. Both definitions and calls report `[BISON] Routine ... detected: <name>()` without executing.
7. **Syntax Error Recovery**: `yyerror()` reports syntax errors with the line number, and the rule `error ';' { yyerrok; }` allows recovery to the next statement.

---

## 6. Compliance with Laboratory Constraints

| Constraint | Verification |
| :--- | :--- |
| Plain C (`gcc`) only | Compiled cleanly with `gcc -Wall -Wextra` (zero warnings, zero C++). |
| No AST, IR, bytecode, stacks, or recursion | Direct single-pass evaluation inside Bison rule actions. |
| No `malloc`, `strdup`, or custom pointers | Fixed arrays (`sym[26]`, `visited[26]`, `vtype[26]`, `kw_count[15]`) and value-only `%union`. |
| Single-character variables (`a`–`z`) | Mapped directly via `*yytext - 'a'` into 26-element arrays. |
| Semantic & runtime checks | `visited[26]` checks for undeclared/redeclared variables; zero-divisor checks for `/` and `%`. |
| Single-layer conditionals & loops | Evaluated directly in C without nesting or multi-statement loop ASTs. |
| Detection-only functions | Routines and routine calls are syntactically validated and logged without execution. |

---

## 7. Build, Execution, and Experimental Results

### 7.1 Compilation and Execution Commands

```powershell
bison -d -Wcounterexamples nova.y
flex nova.l
gcc -Wall -Wextra lex.yy.c nova.tab.c -lm -o nova.exe
.\nova.exe input.txt > output.txt
```

Running `bison -d -Wcounterexamples nova.y` produces **0 shift/reduce conflicts** and **0 reduce/reduce conflicts**, and `gcc -Wall -Wextra` compiles with **0 warnings and 0 errors**.

### 7.2 Sample Test Coverage (`input.txt` and `output.txt`)

The test program in `input.txt` validates all implemented language features. Observed outputs recorded in `output.txt` include:

- **Routine Detection**: Both `calc_thrust()` and `ping()` definitions and calls are detected by Flex and Bison without executing their bodies.
- **Arithmetic & Relational Evaluation**: `5.5 * 9.8` evaluates to `53.90`; `10 + 3 * 2` evaluates to `16`; `10 % 3` evaluates to `1`; `2 ** 4` evaluates to `16`; `10 > 3` evaluates to `1`.
- **Conditional Execution**: The `detect / redetect / fallback` chain prints `Status: NOMINAL`, and the `detect / fallback` statement prints `b equals 3`.
- **Loop Execution**: `orbit i in 1..3` outputs `1`, `2`, `3`; `orbit j in 1..5` accumulates `s = 15`; `cruise c--` with `c = 3` prints `Hi` three times.
- **Error Diagnostics**: Properly detects redeclaration of `a`, undeclared variables `x` and `z`, division by zero (`10 / 0`), and modulo by zero (`10 % 0`) with exact line numbers.
- **Flex Lexical Summary**: Reports `Total Keywords: 82` alongside the exact occurrence count of every NOVA keyword (`ignite: 1`, `do: 11`, `end: 8`, `routine: 2`, `ret: 2`, `flux: 9`, `i32: 5`, `f32: 7`, `detect: 2`, `redetect: 1`, `fallback: 2`, `orbit: 2`, `in: 2`, `cruise: 1`, `transmit: 27`).

---

## 8. Conclusion

The NOVA compiler successfully integrates lexical analysis in Flex with LALR(1) syntax and semantic evaluation in Bison using plain C. Every feature—including custom NOVA syntax, fixed-table variable management, expression evaluation, single-layer conditionals and loops, detection-only routines, error checking, and Flex lexical statistics—adheres strictly to the laboratory constraints while maintaining a clean, conflict-free grammar suitable for academic demonstration and viva examination.
