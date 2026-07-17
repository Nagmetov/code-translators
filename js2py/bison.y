%{
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>

extern int yylex();
void yyerror(const char* s);

char* format_str(const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    char* res = NULL;
    if (vasprintf(&res, fmt, args) == -1) return NULL;
    va_end(args);
    return res;
}

char* indent_block(char* code) {
    if (!code || strlen(code) == 0) return strdup("    pass\n");
    char* result = (char*)malloc(strlen(code) * 2 + 128); 
    result[0] = '\0';
    char* saveptr;
    char* line = strtok_r(code, "\n", &saveptr);
    while (line != NULL) {
        strcat(result, "    ");
        strcat(result, line);
        strcat(result, "\n");
        line = strtok_r(NULL, "\n", &saveptr);
    }
    free(code);
    return result;
}
%}

%union {
    char* sval;
}

%token <sval> IDENT NUMBER
%token LET IF ELSE WHILE FOR PRINT
%token PLUS MINUS MULT DIV ASSIGN INC
%token EQ NEQ LT GT LE GE
%token LPAREN RPAREN LBRACE RBRACE SEMI
%token FUNCTION RETURN COMMA

%left EQ NEQ LT GT LE GE
%left PLUS MINUS
%left MULT DIV

%type <sval> expression statement statement_list program block arg_list exp_list

%%

program:
    statement_list { printf("%s\n", $1); free($1); }
    ;

statement_list:
      statement_list statement { $$ = format_str("%s%s\n", $1, $2); free($1); free($2); }
    | /* empty */ { $$ = strdup(""); }
    ;

statement:
      LET IDENT ASSIGN expression SEMI { $$ = format_str("%s = %s", $2, $4); free($2); free($4); }
    | IDENT ASSIGN expression SEMI { $$ = format_str("%s = %s", $1, $3); free($1); free($3); }
    | PRINT LPAREN expression RPAREN SEMI { $$ = format_str("print(%s)", $3); free($3); }
    
    | FOR LPAREN LET IDENT ASSIGN expression SEMI IDENT LT expression SEMI IDENT INC RPAREN block {
        char* ind = indent_block($15);
        // JS: for(let i = 0; i < 10; i++) -> PY: for i in range(0, 10):
        $$ = format_str("for %s in range(%s, %s):\n%s", $4, $6, $10, ind);
        free($4); free($6); free($8); free($10); free($12); free(ind);
    }

    | IF LPAREN expression RPAREN block ELSE block {
        char* i_if = indent_block($5); char* i_el = indent_block($7);
        $$ = format_str("if %s:\n%selse:\n%s", $3, i_if, i_el);
        free($3); free(i_if); free(i_el);
    }
    | IF LPAREN expression RPAREN block {
        char* i_if = indent_block($5);
        $$ = format_str("if %s:\n%s", $3, i_if);
        free($3); free(i_if);
    }
    | FUNCTION IDENT LPAREN arg_list RPAREN block {
        char* ind = indent_block($6);
        $$ = format_str("def %s(%s):\n%s", $2, $4, ind);
        free($2); free($4); free(ind);
    }
    | RETURN expression SEMI {
        $$ = format_str("return %s", $2);
        free($2);
    }
    // Вызов функции как отдельная инструкция (например: do_something();)
    | IDENT LPAREN exp_list RPAREN SEMI {
        $$ = format_str("%s(%s)", $1, $3);
        free($1); free($3);
    }
    ;

// Список аргументов при ОБЪЯВЛЕНИИ (только имена)
arg_list:
      arg_list COMMA IDENT { $$ = format_str("%s, %s", $1, $3); free($1); free($3); }
    | IDENT                { $$ = $1; }
    | /* empty */          { $$ = strdup(""); }
    ;

// Список аргументов при ВЫЗОВЕ (любые выражения)
exp_list:
      exp_list COMMA expression { $$ = format_str("%s, %s", $1, $3); free($1); free($3); }
    | expression                { $$ = $1; }
    | /* empty */               { $$ = strdup(""); }
    ;




expression:
      expression PLUS expression  { $$ = format_str("%s + %s", $1, $3); free($1); free($3); }
    | expression MINUS expression { $$ = format_str("%s - %s", $1, $3); free($1); free($3); }
    | expression MULT expression  { $$ = format_str("%s * %s", $1, $3); free($1); free($3); }
    | expression DIV expression   { $$ = format_str("%s / %s", $1, $3); free($1); free($3); }
    | expression GT expression    { $$ = format_str("%s > %s", $1, $3); free($1); free($3); }
    | expression LT expression    { $$ = format_str("%s < %s", $1, $3); free($1); free($3); }
    | NUMBER { $$ = $1; }
    | IDENT  { $$ = $1; }
    // Вызов функции как ВЫРАЖЕНИЕ (например: let x = calc(a, b);)
    | IDENT LPAREN exp_list RPAREN {
        $$ = format_str("%s(%s)", $1, $3);
        free($1); free($3);
    }
    | LPAREN expression RPAREN { $$ = format_str("(%s)", $2); free($2); }

block:
      LBRACE statement_list RBRACE { $$ = $2; }
    ;
%%

void yyerror(const char* s) { fprintf(stderr, "Error: %s\n", s); }

int main() { return yyparse(); }
