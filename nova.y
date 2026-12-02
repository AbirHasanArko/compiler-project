/* NOVA Compiler (Minimal Lab 4 C Edition) - Bison Parser */

%{
    #include <stdio.h>
    #include <stdlib.h>
    #include <math.h>

    int yylex(void);
    void yyerror(const char *s);
    extern int yylineno;
    extern FILE *yyin;
    void print_lex_summary(void);

    double sym[26];     /* Values for variables a-z */
    int visited[26];    /* 0 = undeclared, 1 = declared */
    int vtype[26];      /* 0 = i32 (int), 1 = f32 (float/double), 2 = ch8 (char) */
    int is_char_expr = 0; /* 1 if last expr is a ch8 char value */
%}

%union {
    int ival;
    double dval;
    char str[100];
}

%token IGNITE DO END ROUTINE RET FLUX T_I32 T_F32 T_CH8
%token DETECT REDETECT FALLBACK ORBIT IN CRUISE TRANSMIT
%token POW RANGE ARROW DEC LE GE EQ NE
%token <ival> INT_NUM VAR CHAR_LIT
%token <dval> FLOAT_NUM
%token <str> STRING FUNC_ID

%type <dval> expr
%type <ival> type_spec

%left EQ NE
%left '<' '>' LE GE
%left '+' '-'
%left '*' '/' '%'
%right UMINUS
%right POW

%%

program:
        routine_list IGNITE DO stmt_list END
        ;

routine_list:
        /* empty */
        | routine_list routine_def
        ;

/* Detection-only function (routine) definitions - body is not executed */
routine_def:
        ROUTINE FUNC_ID '(' opt_params ')' opt_ret_type DO routine_body END {
            printf("[BISON] Routine definition detected: %s()\n", $2);
        }
        ;

opt_params:
        /* empty */
        | param_list
        ;

param_list:
        param
        | param_list ',' param
        ;

param:
        VAR ':' type_spec
        ;

opt_ret_type:
        /* empty */
        | ARROW type_spec
        ;

routine_body:
        /* empty */
        | routine_body routine_stmt
        ;

routine_stmt:
        FLUX VAR ':' type_spec ';'
        | FLUX VAR ':' type_spec '=' r_expr ';'
        | VAR '=' r_expr ';'
        | TRANSMIT '(' r_expr ')' ';'
        | TRANSMIT '(' STRING ')' ';'
        | RET ';'
        | RET r_expr ';'
        ;

r_expr:
        INT_NUM
        | FLOAT_NUM
        | CHAR_LIT
        | VAR
        | r_expr '+' r_expr
        | r_expr '-' r_expr
        | r_expr '*' r_expr
        | r_expr '/' r_expr
        | r_expr '%' r_expr
        | r_expr POW r_expr
        | '-' r_expr %prec UMINUS
        | '(' r_expr ')'
        | r_expr '<' r_expr
        | r_expr '>' r_expr
        | r_expr LE r_expr
        | r_expr GE r_expr
        | r_expr EQ r_expr
        | r_expr NE r_expr
        ;

/* Main execution capsule statements */
stmt_list:
        /* empty */
        | stmt_list stmt
        ;

stmt:
        decl_stmt
        | assign_stmt
        | transmit_stmt
        | detect_stmt
        | orbit_stmt
        | cruise_stmt
        | func_call_stmt
        | error ';' { yyerrok; }
        ;

type_spec:
        T_I32   { $$ = 0; }
        | T_F32 { $$ = 1; }
        | T_CH8 { $$ = 2; }
        ;

decl_stmt:
        FLUX VAR ':' type_spec ';' {
            if (visited[$2]) {
                printf("[ERROR] Line %d: Variable '%c' already declared\n", yylineno, $2 + 'a');
            } else {
                visited[$2] = 1;
                vtype[$2] = $4;
                sym[$2] = 0.0;
            }
        }
        | FLUX VAR ':' type_spec '=' expr ';' {
            if (visited[$2]) {
                printf("[ERROR] Line %d: Variable '%c' already declared\n", yylineno, $2 + 'a');
            } else {
                visited[$2] = 1;
                vtype[$2] = $4;
                if ($4 == 0) {
                    sym[$2] = (int)$6;
                } else if ($4 == 2) {
                    sym[$2] = (char)(int)$6;
                } else {
                    sym[$2] = $6;
                }
            }
        }
        ;

assign_stmt:
        VAR '=' expr ';' {
            if (!visited[$1]) {
                printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $1 + 'a');
            } else {
                if (vtype[$1] == 0) {
                    sym[$1] = (int)$3;
                } else if (vtype[$1] == 2) {
                    sym[$1] = (char)(int)$3;
                } else {
                    sym[$1] = $3;
                }
            }
        }
        ;

transmit_stmt:
        TRANSMIT '(' STRING ')' ';' {
            printf("%s\n", $3);
        }
        | TRANSMIT '(' expr ')' ';' {
            if (is_char_expr) {
                printf("%c\n", (char)(int)$3);
            } else if ($3 == (int)$3) {
                printf("%d\n", (int)$3);
            } else {
                printf("%.2f\n", $3);
            }
            is_char_expr = 0;
        }
        ;

/* Single-layer conditionals evaluated directly in C */
detect_stmt:
        DETECT expr DO TRANSMIT '(' STRING ')' ';' END {
            if ($2) {
                printf("%s\n", $6);
            }
        }
        | DETECT expr DO TRANSMIT '(' expr ')' ';' END {
            if ($2) {
                if ($6 == (int)$6) printf("%d\n", (int)$6);
                else printf("%.2f\n", $6);
            }
        }
        | DETECT expr DO VAR '=' expr ';' END {
            if ($2) {
                if (!visited[$4]) {
                    printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $4 + 'a');
                } else {
                    sym[$4] = (vtype[$4] == 0) ? (int)$6 : $6;
                }
            }
        }
        | DETECT expr DO TRANSMIT '(' STRING ')' ';'
          FALLBACK DO TRANSMIT '(' STRING ')' ';' END {
            if ($2) {
                printf("%s\n", $6);
            } else {
                printf("%s\n", $13);
            }
        }
        | DETECT expr DO TRANSMIT '(' expr ')' ';'
          FALLBACK DO TRANSMIT '(' expr ')' ';' END {
            if ($2) {
                if ($6 == (int)$6) printf("%d\n", (int)$6);
                else printf("%.2f\n", $6);
            } else {
                if ($13 == (int)$13) printf("%d\n", (int)$13);
                else printf("%.2f\n", $13);
            }
        }
        | DETECT expr DO VAR '=' expr ';'
          FALLBACK DO VAR '=' expr ';' END {
            if ($2) {
                if (!visited[$4]) {
                    printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $4 + 'a');
                } else {
                    sym[$4] = (vtype[$4] == 0) ? (int)$6 : $6;
                }
            } else {
                if (!visited[$10]) {
                    printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $10 + 'a');
                } else {
                    sym[$10] = (vtype[$10] == 0) ? (int)$12 : $12;
                }
            }
        }
        | DETECT expr DO TRANSMIT '(' STRING ')' ';'
          REDETECT expr DO TRANSMIT '(' STRING ')' ';'
          FALLBACK DO TRANSMIT '(' STRING ')' ';' END {
            if ($2) {
                printf("%s\n", $6);
            } else if ($10) {
                printf("%s\n", $14);
            } else {
                printf("%s\n", $21);
            }
        }
        | DETECT expr DO VAR '=' expr ';'
          REDETECT expr DO VAR '=' expr ';'
          FALLBACK DO VAR '=' expr ';' END {
            if ($2) {
                if (!visited[$4]) printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $4 + 'a');
                else sym[$4] = (vtype[$4] == 0) ? (int)$6 : $6;
            } else if ($9) {
                if (!visited[$11]) printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $11 + 'a');
                else sym[$11] = (vtype[$11] == 0) ? (int)$13 : $13;
            } else {
                if (!visited[$17]) printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $17 + 'a');
                else sym[$17] = (vtype[$17] == 0) ? (int)$19 : $19;
            }
        }
        ;

/* Single-layer orbit (for) loops executed directly in C */
orbit_stmt:
        ORBIT VAR IN expr RANGE expr DO TRANSMIT '(' STRING ')' ';' END {
            int start = (int)$4;
            int stop = (int)$6;
            int k;
            visited[$2] = 1;
            vtype[$2] = 0;
            for (k = start; k <= stop; k++) {
                sym[$2] = k;
                printf("%s\n", $10);
            }
        }
        | ORBIT VAR IN expr RANGE expr DO TRANSMIT '(' VAR ')' ';' END {
            int start = (int)$4;
            int stop = (int)$6;
            int k;
            visited[$2] = 1;
            vtype[$2] = 0;
            for (k = start; k <= stop; k++) {
                sym[$2] = k;
                if (!visited[$10]) {
                    printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $10 + 'a');
                    break;
                }
                if (sym[$10] == (int)sym[$10]) printf("%d\n", (int)sym[$10]);
                else printf("%.2f\n", sym[$10]);
            }
        }
        | ORBIT VAR IN expr RANGE expr DO VAR '=' VAR '+' VAR ';' END {
            int start = (int)$4;
            int stop = (int)$6;
            int k;
            visited[$2] = 1;
            vtype[$2] = 0;
            for (k = start; k <= stop; k++) {
                sym[$2] = k;
                if (!visited[$8] || !visited[$10] || !visited[$12]) {
                    printf("[ERROR] Line %d: Undeclared variable in orbit loop\n", yylineno);
                    break;
                }
                sym[$8] = sym[$10] + sym[$12];
                if (vtype[$8] == 0) sym[$8] = (int)sym[$8];
            }
        }
        | ORBIT VAR IN expr RANGE expr DO VAR '=' VAR '+' INT_NUM ';' END {
            int start = (int)$4;
            int stop = (int)$6;
            int k;
            visited[$2] = 1;
            vtype[$2] = 0;
            for (k = start; k <= stop; k++) {
                sym[$2] = k;
                if (!visited[$8] || !visited[$10]) {
                    printf("[ERROR] Line %d: Undeclared variable in orbit loop\n", yylineno);
                    break;
                }
                sym[$8] = sym[$10] + $12;
                if (vtype[$8] == 0) sym[$8] = (int)sym[$8];
            }
        }
        | ORBIT VAR IN expr RANGE expr DO VAR '=' VAR '-' INT_NUM ';' END {
            int start = (int)$4;
            int stop = (int)$6;
            int k;
            visited[$2] = 1;
            vtype[$2] = 0;
            for (k = start; k <= stop; k++) {
                sym[$2] = k;
                if (!visited[$8] || !visited[$10]) {
                    printf("[ERROR] Line %d: Undeclared variable in orbit loop\n", yylineno);
                    break;
                }
                sym[$8] = sym[$10] - $12;
                if (vtype[$8] == 0) sym[$8] = (int)sym[$8];
            }
        }
        ;

/* Single-layer cruise (while(i--)) loops executed directly in C */
cruise_stmt:
        CRUISE VAR DEC DO TRANSMIT '(' STRING ')' ';' END {
            if (!visited[$2]) {
                printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $2 + 'a');
            } else {
                while ((int)sym[$2] > 0) {
                    sym[$2] = (int)sym[$2] - 1;
                    printf("%s\n", $7);
                }
            }
        }
        | CRUISE VAR DEC DO TRANSMIT '(' VAR ')' ';' END {
            if (!visited[$2]) {
                printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $2 + 'a');
            } else {
                while ((int)sym[$2] > 0) {
                    sym[$2] = (int)sym[$2] - 1;
                    if (!visited[$7]) {
                        printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $7 + 'a');
                        break;
                    }
                    if (sym[$7] == (int)sym[$7]) printf("%d\n", (int)sym[$7]);
                    else printf("%.2f\n", sym[$7]);
                }
            }
        }
        | CRUISE VAR DEC DO VAR '=' VAR '+' VAR ';' END {
            if (!visited[$2]) {
                printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $2 + 'a');
            } else {
                while ((int)sym[$2] > 0) {
                    sym[$2] = (int)sym[$2] - 1;
                    if (!visited[$5] || !visited[$7] || !visited[$9]) {
                        printf("[ERROR] Line %d: Undeclared variable in cruise loop\n", yylineno);
                        break;
                    }
                    sym[$5] = sym[$7] + sym[$9];
                    if (vtype[$5] == 0) sym[$5] = (int)sym[$5];
                }
            }
        }
        | CRUISE VAR DEC DO VAR '=' VAR '+' INT_NUM ';' END {
            if (!visited[$2]) {
                printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $2 + 'a');
            } else {
                while ((int)sym[$2] > 0) {
                    sym[$2] = (int)sym[$2] - 1;
                    if (!visited[$5] || !visited[$7]) {
                        printf("[ERROR] Line %d: Undeclared variable in cruise loop\n", yylineno);
                        break;
                    }
                    sym[$5] = sym[$7] + $9;
                    if (vtype[$5] == 0) sym[$5] = (int)sym[$5];
                }
            }
        }
        ;

/* Detection-only function (routine) call */
func_call_stmt:
        FUNC_ID '(' opt_args ')' ';' {
            printf("[BISON] Routine call detected: %s()\n", $1);
        }
        ;

opt_args:
        /* empty */
        | arg_list
        ;

arg_list:
        expr
        | arg_list ',' expr
        ;

expr:
        INT_NUM             { is_char_expr = 0; $$ = (double)$1; }
        | FLOAT_NUM         { is_char_expr = 0; $$ = $1; }
        | CHAR_LIT          { is_char_expr = 1; $$ = (double)$1; }
        | VAR               {
                                if (!visited[$1]) {
                                    printf("[ERROR] Line %d: Undeclared variable '%c'\n", yylineno, $1 + 'a');
                                    is_char_expr = 0;
                                    $$ = 0.0;
                                } else {
                                    is_char_expr = (vtype[$1] == 2) ? 1 : 0;
                                    $$ = sym[$1];
                                }
                            }
        | expr '+' expr     { is_char_expr = 0; $$ = $1 + $3; }
        | expr '-' expr     { is_char_expr = 0; $$ = $1 - $3; }
        | expr '*' expr     { is_char_expr = 0; $$ = $1 * $3; }
        | expr '/' expr     {
                                is_char_expr = 0;
                                if ($3 == 0.0) {
                                    printf("[ERROR] Line %d: Division by zero\n", yylineno);
                                    $$ = 0.0;
                                } else {
                                    $$ = $1 / $3;
                                }
                            }
        | expr '%' expr     {
                                is_char_expr = 0;
                                if ((int)$3 == 0) {
                                    printf("[ERROR] Line %d: Modulo by zero\n", yylineno);
                                    $$ = 0.0;
                                } else {
                                    $$ = (int)$1 % (int)$3;
                                }
                            }
        | expr POW expr     { is_char_expr = 0; $$ = pow($1, $3); }
        | '-' expr %prec UMINUS { is_char_expr = 0; $$ = -$2; }
        | '(' expr ')'      { $$ = $2; }
        | expr '<' expr     { is_char_expr = 0; $$ = ($1 < $3) ? 1.0 : 0.0; }
        | expr '>' expr     { is_char_expr = 0; $$ = ($1 > $3) ? 1.0 : 0.0; }
        | expr LE expr      { is_char_expr = 0; $$ = ($1 <= $3) ? 1.0 : 0.0; }
        | expr GE expr      { is_char_expr = 0; $$ = ($1 >= $3) ? 1.0 : 0.0; }
        | expr EQ expr      { is_char_expr = 0; $$ = ($1 == $3) ? 1.0 : 0.0; }
        | expr NE expr      { is_char_expr = 0; $$ = ($1 != $3) ? 1.0 : 0.0; }
        ;

%%

void yyerror(const char *s) {
    printf("[SYNTAX ERROR] Line %d: %s\n", yylineno, s);
}

int main(int argc, char **argv) {
    if (argc > 1) {
        yyin = fopen(argv[1], "r");
        if (!yyin) {
            printf("Error: Cannot open input file\n");
            return 1;
        }
    }
    yyparse();
    print_lex_summary();
    return 0;
}
