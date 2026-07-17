%{
#define _GNU_SOURCE
#define YYDEBUG 1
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
    if (!code || strlen(code) == 0) return strdup("    // empty\n");
    
    // Выделяем с запасом: на каждую строку +4 пробела
    char* result = (char*)calloc(1, strlen(code) * 2 + 512);
    char* code_copy = strdup(code); // Работаем с копией, т.к. strtok меняет строку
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

int header_printed = 0;
void print_header() {
    if (!header_printed) {
        printf("#include <iostream>\n#include <string>\nusing namespace std;\n\n");
        header_printed = 1;
    }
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

/* Токены */
%token <sval> IDENT NUMBER STRING_LITERAL
%token DEF IF ELSE RETURN PRINT NEWLINE INDENT DEDENT WHILE FOR
%token COLON COMMA LPAREN RPAREN PLUS MULT ASSIGN EQ

/* ТИПЫ (Важно: program убран из списка) */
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
          print_header();
          printf("int main() {\n%s\n    return 0;\n}\n", $1.main_body);
          fflush(stdout);
      }
    ;

program_elements:
      program_elements statement {
          // Если это функция — печатаем её в ГЛОБАЛЬНУЮ область СРАЗУ
          if (strncmp($2, "int ", 4) == 0 && strchr($2, '(') != NULL) {
              print_header();
              printf("%s\n\n", $2); 
              $$.main_body = $1.main_body;
          } else {
              // Если это обычный код — копим для main
              $$.main_body = format_str("%s%s\n", $1.main_body, $2);
          }
          free($2);
      }
    | program_elements NEWLINE { $$ = $1; }
    | /* empty */ { $$.main_body = strdup(""); }

/* 2. Уровень внутри блоков (def/if) */
inner_statement_list:
      inner_statement_list statement { 
          $$ = format_str("%s%s\n", $1, $2); 
          free($1); free($2); 
      }
    | inner_statement_list NEWLINE { $$ = $1; }
    | /* empty */ { $$ = strdup(""); }
    ;

statement:
      IDENT ASSIGN expression {
          const char* type = (strchr($3, '"')) ? "string" : "int";
          $$ = format_str("%s %s = %s;", type, $1, $3);
      }
    | PRINT LPAREN expression RPAREN {
          $$ = format_str("cout << %s << endl;", $3);
      }
    | DEF IDENT LPAREN opt_arg_list RPAREN block { 
          // Здесь block уже включает в себя COLON и все остальное
          $$ = format_str("int %s(%s) {\n%s    return 0;\n}", $2, $4, $6);
      }
    | IF expression block { 
        // block уже содержит внутри себя отступы и переводы строк
        $$ = format_str("if (%s) {\n%s}", $2, $3); 
      }
    | RETURN expression {
          $$ = format_str("return %s;", $2);
      }
    ;

block:
      COLON NEWLINE INDENT inner_statement_list DEDENT {
          $$ = indent_block($4);
          free($4);
      }
    | COLON statement {
          // Для краткой записи типа if x: print(x)
          char* indented = format_str("    %s\n", $2);
          $$ = indented;
      }
    ;

opt_arg_list:
      arg_elements { $$ = $1; }
    | /* empty */  { $$ = strdup(""); }
    ;

arg_elements:
      arg_elements COMMA IDENT { $$ = format_str("%s, int %s", $1, $3); free($1); free($3); }
    | IDENT { $$ = format_str("int %s", $1); free($1); }
    ;

exp_list:
      exp_list COMMA expression { $$ = format_str("%s, %s", $1, $3); free($1); free($3); }
    | expression { $$ = $1; }
    | /* empty */ { $$ = strdup(""); }
    ;

expression:
      expression PLUS expression  { $$ = format_str("%s + %s", $1, $3); free($1); free($3); }
    | expression MULT expression  { $$ = format_str("%s * %s", $1, $3); free($1); free($3); }
    | expression EQ expression    { $$ = format_str("%s == %s", $1, $3); free($1); free($3); }
    | NUMBER { $$ = $1; }
    | STRING_LITERAL { $$ = $1; }
    | IDENT  { $$ = $1; }
    | IDENT LPAREN exp_list RPAREN { $$ = format_str("%s(%s)", $1, $3); free($1); free($3); }
    ;

%%

void yyerror(const char* s) { fprintf(stderr, "Error: %s\n", s); }
int main() {
    //yydebug = 1; // Раскомментируй эту строку, если хочешь видеть каждый шаг парсера
    return yyparse();
}
