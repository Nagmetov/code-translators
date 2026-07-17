%option noyywrap

%{
#include <stdio.h>
#include <string.h>
#include "bison.tab.h"

int indent_stack[100] = {0};
int level = 0;
int pending_dedents = 0;

// Специальная функция-обертка, чтобы Bison получал все DEDENT по очереди
 int get_next_token();
#define YY_DECL int yylex()
%}

DIGIT   [0-9]+
ID      [a-zA-Z_][a-zA-Z0-9_]*

%%

%{
    /* ПРАВИЛО №0: Если есть накопленные DEDENT, отдаем их в первую очередь */
    if (pending_dedents > 0) {
        pending_dedents--;
        return DEDENT;
    }
%}

^[ \t]*\n   { /* Пропускаем пустые строки */ }
^[ \t]*#.* { /* Пропускаем комментарии */ }

    /* 1. Логика отступов в начале строки */
^[ \t]+ {
    int current_indent = strlen(yytext);
    if (current_indent > indent_stack[level]) {
        indent_stack[++level] = current_indent;
        return INDENT;
    } else if (current_indent < indent_stack[level]) {
        while (level > 0 && indent_stack[level] > current_indent) {
            level--;
            pending_dedents++;
        }
        // Выдаем первый DEDENT сразу
        if (pending_dedents > 0) {
            pending_dedents--;
            return DEDENT;
        }
    }
}

    /* 2. Если строка началась БЕЗ отступа, но мы были в блоке */
^[^ \t\n] {
    if (level > 0) {
        while (level > 0) {
            level--;
            pending_dedents++;
        }
        yyless(0); // Вернуть символ в поток
        if (pending_dedents > 0) {
            pending_dedents--;
            return DEDENT;
        }
    }
    REJECT; // Переходим к обычным правилам (IDENT и т.д.)
}


"for"       { return FOR; }
"while"     { return WHILE; }
"def"       { return DEF; }
"if"        { return IF; }
"return"    { return RETURN; }
"print"     { return PRINT; }

{DIGIT}     { yylval.sval = strdup(yytext); return NUMBER; }
{ID}        { yylval.sval = strdup(yytext); return IDENT; }

\"([^\\\"]|\\.)*\" { yylval.sval = strdup(yytext); return STRING_LITERAL; }
"=="        { return EQ; }
":"         { return COLON; }
"("         { return LPAREN; }
")"         { return RPAREN; }
"+"         { return PLUS; }
"*"         { return MULT; }
"="         { return ASSIGN; }
","         { return COMMA; }

\n          { return NEWLINE; }
[ \t\r]+    { /* Игнорировать пробелы внутри строк */ }

<<EOF>> {
    if (level > 0) {
        level--;
        // Мы не можем просто вернуть DEDENT здесь, если их несколько.
        // Но для завершения одного уровня:
        return DEDENT;
    }
    return 0; // Сигнал для Bison, что файл ПОЛНОСТЬЮ закончен
    }

.           { return yytext[0]; }

%%
