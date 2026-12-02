/* NOVA Compiler (Minimal Lab 4 C Edition) - Flex Lexer */

%option noyywrap yylineno nounput noinput

%{
    #include <stdio.h>
    #include <stdlib.h>
    #include "nova.tab.h"

    int total_keywords = 0;
    int kw_count[16];
%}

%%

"//".*                      { /* ignore single-line comment */ }
"/*"([^*]|\*+[^*/])*\*+"/"  { /* ignore multi-line comment */ }

"ignite"        { total_keywords++; kw_count[0]++;  return IGNITE; }
"do"            { total_keywords++; kw_count[1]++;  return DO; }
"end"           { total_keywords++; kw_count[2]++;  return END; }
"routine"       {
                    total_keywords++; kw_count[3]++;
                    printf("[FLEX] Routine keyword detected (line %d)\n", yylineno);
                    return ROUTINE;
                }
"ret"           { total_keywords++; kw_count[4]++;  return RET; }
"flux"          { total_keywords++; kw_count[5]++;  return FLUX; }
"i32"           { total_keywords++; kw_count[6]++;  return T_I32; }
"f32"           { total_keywords++; kw_count[7]++;  return T_F32; }
"ch8"           { total_keywords++; kw_count[15]++; return T_CH8; }
"detect"        {
                    total_keywords++; kw_count[8]++;
                    printf("[FLEX] Conditional (detect) detected (line %d)\n", yylineno);
                    return DETECT;
                }
"redetect"      { total_keywords++; kw_count[9]++;  return REDETECT; }
"fallback"      { total_keywords++; kw_count[10]++; return FALLBACK; }
"orbit"         {
                    total_keywords++; kw_count[11]++;
                    printf("[FLEX] Orbit loop detected (line %d)\n", yylineno);
                    return ORBIT;
                }
"in"            { total_keywords++; kw_count[12]++; return IN; }
"cruise"        {
                    total_keywords++; kw_count[13]++;
                    printf("[FLEX] Cruise loop detected (line %d)\n", yylineno);
                    return CRUISE;
                }
"transmit"      { total_keywords++; kw_count[14]++; return TRANSMIT; }

"**"            { return POW; }
".."            { return RANGE; }
"->"            { return ARROW; }
"--"            { return DEC; }
"<="            { return LE; }
">="            { return GE; }
"=="            { return EQ; }
"!="            { return NE; }

[0-9]+\.[0-9]+  {
                    yylval.dval = atof(yytext);
                    return FLOAT_NUM;
                }

[0-9]+          {
                    yylval.ival = atoi(yytext);
                    return INT_NUM;
                }

\'[^'\\\n]\'    {
                    yylval.ival = yytext[1];
                    return CHAR_LIT;
                }

\"[^\"\n]*\"    {
                    int i;
                    for (i = 0; i < 99 && yytext[i + 1] != '"' && yytext[i + 1] != '\0'; i++) {
                        yylval.str[i] = yytext[i + 1];
                    }
                    yylval.str[i] = '\0';
                    return STRING;
                }

[a-z]           {
                    yylval.ival = *yytext - 'a';
                    return VAR;
                }

[a-zA-Z_][a-zA-Z0-9_]+ {
                    int i;
                    for (i = 0; i < 99 && yytext[i] != '\0'; i++) {
                        yylval.str[i] = yytext[i];
                    }
                    yylval.str[i] = '\0';
                    return FUNC_ID;
                }

[-+*/%<>=():;,] { return *yytext; }

[ \t\r\n]+      { /* ignore whitespace */ }

.               {
                    printf("[FLEX ERROR] Line %d: Unknown character '%s'\n", yylineno, yytext);
                }

%%

void print_lex_summary(void) {
    printf("\n--- Lexical Summary (Flex) ---\n");
    printf("Total Keywords: %d\n", total_keywords);
    printf("ignite: %d\n", kw_count[0]);
    printf("do: %d\n", kw_count[1]);
    printf("end: %d\n", kw_count[2]);
    printf("routine: %d\n", kw_count[3]);
    printf("ret: %d\n", kw_count[4]);
    printf("flux: %d\n", kw_count[5]);
    printf("i32: %d\n", kw_count[6]);
    printf("f32: %d\n", kw_count[7]);
    printf("ch8: %d\n", kw_count[15]);
    printf("detect: %d\n", kw_count[8]);
    printf("redetect: %d\n", kw_count[9]);
    printf("fallback: %d\n", kw_count[10]);
    printf("orbit: %d\n", kw_count[11]);
    printf("in: %d\n", kw_count[12]);
    printf("cruise: %d\n", kw_count[13]);
    printf("transmit: %d\n", kw_count[14]);
}
