%option noyywrap

%{
#include <string.h>
#include "bison.tab.h"
%}

DIGIT   [0-9]+
ID      [a-zA-Z_][a-zA-Z0-9_]*
WS      [ \t\r\n]+

%%

"let"       { return LET; }
"if"        { return IF; }
"else"      { return ELSE; }
"while"     { return WHILE; }
"for"       { return FOR; }
"print"     { return PRINT; }

"++"        { return INC; }
"=="        { return EQ; }
"!="        { return NEQ; }
"<="        { return LE; }
">="        { return GE; }
"<"         { return LT; }
">"         { return GT; }

"+"         { return PLUS; }
"-"         { return MINUS; }
"*"         { return MULT; }
"/"         { return DIV; }
"="         { return ASSIGN; }
"("         { return LPAREN; }
")"         { return RPAREN; }
"{"         { return LBRACE; }
"}"         { return RBRACE; }
";"         { return SEMI; }

"function"  { return FUNCTION; }
"return"    { return RETURN; }
","         { return COMMA; }

{DIGIT}     { yylval.sval = strdup(yytext); return NUMBER; }
{ID}        { yylval.sval = strdup(yytext); return IDENT; }

{WS}        ;
.           { printf("Lexical error: %s\n", yytext); }

%%
