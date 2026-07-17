%{
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>

extern int yylex();
void yyerror(const char* s);

// Безопасное форматирование строк
char* format_str(const char* fmt, ...) {
    va_list args;
    va_start(args, fmt);
    char* res = NULL;
    if (vasprintf(&res, fmt, args) == -1) return NULL;
    va_end(args);
    return res;
}

// Добавление отступов (для блоков внутри функций и циклов)
char* indent_block(char* code) {
    if (!code || strlen(code) == 0) return strdup("    // empty\n");
    char* result = (char*)calloc(1, strlen(code) * 2 + 512);
    char* code_copy = strdup(code); 
    char* saveptr;
    char* line = strtok_r(code_copy, "\n", &saveptr);
    while (line != NULL) {
        strcat(result, "    ");
        strcat(result, line);
        strcat(result, "\n");
        line = strtok_r(NULL, "\n", &saveptr);
    }
    free(code_copy);
    return result;
}
%}

%code requires {
    struct CodeBundle {
        char* globals;
        char* main_body;
    };
}

%union {
    char* sval;
    struct CodeBundle bundle; 
}

%token <sval> IDENT NUMBER STRING_LITERAL
%token DEF IF ELSE RETURN PRINT NEWLINE INDENT DEDENT FOR WHILE
%token COLON COMMA LPAREN RPAREN PLUS MULT ASSIGN EQ

%type <sval> inner_statement_list statement expression block opt_arg_list arg_elements exp_list
%type <bundle> program_elements

%left EQ
%left PLUS
%left MULT

%%

start_node:
    program { exit(0); }
    ;

program:
    program_elements {
        printf("package main\n\nimport \"fmt\"\n\n");
        // Сначала печатаем все функции (глобальную область)
        if ($1.globals) printf("%s\n", $1.globals);
        
        // Затем формируем main
        char* main_indented = indent_block($1.main_body);
        printf("func main() {\n%s}\n", main_indented);
        
        free(main_indented);
    }
    ;

program_elements:
      program_elements statement {
          // Если statement начинается с func, отправляем в globals
          if (strncmp($2, "func ", 5) == 0) {
              $$.globals = format_str("%s%s\n", $1.globals, $2);
              $$.main_body = $1.main_body;
          } else {
              $$.globals = $1.globals;
              $$.main_body = format_str("%s%s\n", $1.main_body, $2);
          }
      }
    | program_elements NEWLINE { $$ = $1; }
    | /* empty */ { 
          $$.globals = strdup(""); 
          $$.main_body = strdup(""); 
      }
    ;

inner_statement_list:
      inner_statement_list statement { $$ = format_str("%s%s\n", $1, $2); free($1); }
    | inner_statement_list NEWLINE   { $$ = $1; }
    | /* empty */                    { $$ = strdup(""); }
    ;

statement:
      IDENT ASSIGN expression { $$ = format_str("%s := %s", $1, $3); }
    | PRINT LPAREN expression RPAREN { $$ = format_str("fmt.Println(%s)", $3); }
    | DEF IDENT LPAREN opt_arg_list RPAREN block { 
          // Python def -> Go func. Возвращаем int по умолчанию.
          $$ = format_str("func %s(%s) int {\n%s\n    return 0\n}", $2, $4, $6); 
      }
    | IF expression block { $$ = format_str("if %s {\n%s}", $2, $3); }
    | WHILE expression block { $$ = format_str("for %s {\n%s}", $2, $3); }
    | RETURN expression { $$ = format_str("return %s", $2); }
    ;

block:
      COLON NEWLINE INDENT inner_statement_list DEDENT { $$ = indent_block($4); }
    | COLON statement { $$ = format_str("    %s\n", $2); }
    ;

opt_arg_list:
      arg_elements { $$ = $1; }
    | /* empty */  { $$ = strdup(""); }
    ;

arg_elements:
      arg_elements COMMA IDENT { $$ = format_str("%s, %s int", $1, $3); }
    | IDENT { $$ = format_str("%s int", $1); }
    ;

exp_list:
      exp_list COMMA expression { $$ = format_str("%s, %s", $1, $3); }
    | expression { $$ = $1; }
    | /* empty */ { $$ = strdup(""); }
    ;

expression:
      expression PLUS expression { $$ = format_str("%s + %s", $1, $3); }
    | expression MULT expression { $$ = format_str("%s * %s", $1, $3); }
    | expression EQ expression   { $$ = format_str("%s == %s", $1, $3); }
    | NUMBER { $$ = $1; }
    | STRING_LITERAL { $$ = $1; }
    | IDENT  { $$ = $1; }
    | IDENT LPAREN exp_list RPAREN { $$ = format_str("%s(%s)", $1, $3); }
    | IDENT ASSIGN expression { 
          $$ = format_str("%s = %s", $1, $3); 
      }
    ;

%%

void yyerror(const char* s) { fprintf(stderr, "Error: %s\n", s); }
int main() { return yyparse(); }
