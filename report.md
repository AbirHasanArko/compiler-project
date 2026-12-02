# Compiler Design Laboratory Project Report

**Project Title:** Design and Implementation of the NOVA Language Compiler  
**Tools:** Flex (`nova.l`), Bison (`nova.y`), Plain C (`gcc`)  
**Files:** `nova.l`, `nova.y`, `input.nova`, `output.txt`  
**Submitted By:** [Student Name] | **Student ID:** [Student ID]  
**Submitted To:** [Instructor Name] | **Date:** [Date]

---

## 1. Introduction & Objective
This project presents the design and implementation of a custom mini programming language named **NOVA**, developed using Flex for lexical analysis and Bison for LALR(1) syntax and semantic analysis in plain C (`gcc`). Following the laboratory guidelines, the compiler avoids Abstract Syntax Trees (ASTs), intermediate code, dynamic memory allocation, and pointer-based structures, relying instead on fixed-size arrays (`sym[26]`, `visited[26]`, `vtype[26]`) and direct C evaluation inside Bison actions.

---

## Part I: Language Design & Lexical Analysis (Flex)

### 2. Custom Language Design (NOVA)
NOVA replaces standard C keywords and `{ }` braces with custom keywords and `do ... end` block delimiters:

| Standard Construct | NOVA Keyword(s) | Example |
| :--- | :--- | :--- |
| Main block | `ignite do ... end` | `ignite do ... end` |
| Declaration (`int` / `float` / `char`) | `flux <v>: i32 \| f32 \| ch8` | `flux a: i32 = 10;`, `flux k: ch8 = 'N';` |
| Assignment | `<v> = <expr>;` | `r = m * g;` |
| Output | `transmit(...);` | `transmit("OK");` / `transmit(r);` |
| Conditional (`if / else if / else`) | `detect` / `redetect` / `fallback` | `detect a > 5 do transmit("High"); end` |
| Counted loop (`for`) | `orbit <v> in <a>..<b> do ... end` | `orbit i in 1..3 do transmit(i); end` |
| Countdown loop (`while`) | `cruise <v>-- do ... end` | `cruise c-- do transmit("Hi"); end` |
| Function & return | `routine` / `ret` | `routine ping() do ret; end` |

#### Sample NOVA Program Structure
```nova
routine calc_thrust(m: f32, a: f32) -> f32 do
    flux f: f32 = m * a;
    ret f;
end

ignite do
    flux a: i32 = 10;
    flux m: f32 = 5.5;
    flux g: f32 = 9.8;
    transmit(m * g);

    detect a > 20 do
        transmit("HIGH");
    redetect a > 5 do
        transmit("NOMINAL");
    fallback do
        transmit("LOW");
    end

    orbit i in 1..3 do
        transmit(i);
    end

    flux c: i32 = 3;
    cruise c-- do
        transmit("Hi");
    end

    calc_thrust(m, g);
end
```

### 3. Lexical Analyzer (`nova.l`)
The lexer uses `%option noyywrap yylineno nounput noinput` and defines the following token rules:

| Category | Pattern (Regex) | Action |
| :--- | :--- | :--- |
| Comments | `"//".*`, `"/*"..."*/"` | Ignored |
| Keywords (16) | `ignite`, `do`, `end`, `routine`, `ret`, `flux`, `i32`, `f32`, `ch8`, `detect`, `redetect`, `fallback`, `orbit`, `in`, `cruise`, `transmit` | Increment `total_keywords` & `kw_count[i]`, return token |
| Variables (`VAR`) | `[a-z]` | `yylval.ival = *yytext - 'a'` |
| Routine IDs (`FUNC_ID`) | `[a-zA-Z_][a-zA-Z0-9_]+` | Copy into `yylval.str[100]` via `for` loop |
| Literals | `[0-9]+`, `[0-9]+\.[0-9]+`, `\'[^'\\\n]\'`, `\"[^\"\n]*\"` | `INT_NUM`, `FLOAT_NUM`, `CHAR_LIT`, `STRING` |
| Operators | `**`, `..`, `->`, `--`, `<=`, `>=`, `==`, `!=`, `[-+*/%<>=():;,]` | Return operator / delimiter token |

**Flex Reporting Features:**
- Prints live detection notices with line numbers when `routine`, `detect`, `orbit`, or `cruise` is scanned (e.g., `[FLEX] Orbit loop detected (line 59)`).
- Counts total and per-keyword frequencies in `int total_keywords` and `int kw_count[16]`, displayed at the end via `print_lex_summary()`.

---

## Part II: Syntax Analysis, Grammar & Evaluation (Bison)

### 4. Data Representation & Precedence (`nova.y`)
- **Symbol Tables:** `double sym[26]` (values for `a`–`z`), `int visited[26]` (`0` = undeclared, `1` = declared), `int vtype[26]` (`0` = `i32`, `1` = `f32`, `2` = `ch8`).
- **Semantic Value Union:** `%union { int ival; double dval; char str[100]; }` (value-only, no pointers or `malloc`).
- **Precedence (lowest to highest):** `== !=` → `< > <= >=` → `+ -` → `* / %` → unary `-` (`UMINUS`) → `**` (`POW`, right-associative).

### 5. Core Grammar Rules (BNF)
```text
program        -> routine_list IGNITE DO stmt_list END
routine_def    -> ROUTINE FUNC_ID '(' opt_params ')' opt_ret_type DO routine_body END
stmt           -> decl_stmt | assign_stmt | transmit_stmt | detect_stmt
                | orbit_stmt | cruise_stmt | func_call_stmt | error ';'
decl_stmt      -> FLUX VAR ':' (T_I32 | T_F32 | T_CH8) ['=' expr] ';'
assign_stmt    -> VAR '=' expr ';'
transmit_stmt  -> TRANSMIT '(' (STRING | expr) ')' ';'
detect_stmt    -> DETECT expr DO <stmt> [REDETECT expr DO <stmt>] [FALLBACK DO <stmt>] END
orbit_stmt     -> ORBIT VAR IN expr RANGE expr DO <print_or_arith> END
cruise_stmt    -> CRUISE VAR DEC DO <print_or_arith> END
func_call_stmt -> FUNC_ID '(' opt_args ')' ';'
expr           -> INT_NUM | FLOAT_NUM | VAR | '(' expr ')' | '-' expr
                | expr (+ | - | * | / | % | ** | < | > | <= | >= | == | !=) expr
```

### 6. Semantic Actions & Error Checking
- **Declarations & Assignments:** `visited[idx]` prevents duplicate declarations and detects undeclared variables. Integer (`i32`) values are truncated on assignment.
- **Expressions:** Evaluated directly in C (`pow($1, $3)` for `**`), with explicit division-by-zero and modulo-by-zero checks.
- **Conditionals & Loops:** Single-layer `detect`/`redetect`/`fallback` executes via C `if / else if / else`; `orbit` executes via a C `for` loop; `cruise` executes via a C `while ((int)sym[$2] > 0)` loop.
- **Routines:** Both definitions and calls are syntactically validated and reported (`[BISON] Routine ... detected`) without executing their bodies.
- **Syntax Recovery:** `yyerror()` reports syntax errors with `yylineno`, and `error ';' { yyerrok; }` recovers to the next statement.

---

## 7. Build, Verification & Conclusion

### Compilation & Execution
```powershell
bison -d -Wcounterexamples nova.y
flex nova.l
gcc -Wall -Wextra lex.yy.c nova.tab.c -lm -o nova.exe
.\nova.exe input.nova > output.txt
```

### Results
- **Parser & Compiler Check:** 0 shift/reduce conflicts, 0 reduce/reduce conflicts, and 0 GCC warnings.
- **Test Coverage (`input.nova` → `output.txt`):** Verified `i32`/`f32`/`ch8` declarations and expressions (`5.5 * 9.8 = 53.90`, `ch8` `'N'`, `10 + 3 * 2 = 16`, `2 ** 4 = 16`), conditionals (`NOMINAL`, `b equals 3`), loops (`1..3`, sum `1..5 = 15`, `Hi` × 3), routine detections, error checks (redeclared `a`, undeclared `x`/`z`, division/modulo by zero), and the Flex keyword summary (`Total Keywords: 86`).

### Conclusion
The NOVA compiler cleanly demonstrates Flex-based lexical analysis and Bison-based LALR(1) parsing in plain C, satisfying all laboratory constraints while maintaining an unambiguous, conflict-free design.
