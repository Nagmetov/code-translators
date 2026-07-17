# Code Translators (Flex + Bison)

Три транслятора исходного кода между языками программирования, построенные на связке **Flex** (лексический анализатор) и **Bison** (синтаксический анализатор/генерация кода). Курсовая работа по системному ПО (БГТУ).

Каждый транслятор читает исходный текст через stdin и печатает сгенерированный код в stdout.

## Состав

| Папка | Вход | Выход | Особенности |
|---|---|---|---|
| `c++2py/` | Python-подобный синтаксис (`def`/`if`/`print`, отступы) | C++ | Лексер отслеживает отступы и генерирует токены INDENT/DEDENT (как в CPython) |
| `js2py/` | JS-подобный синтаксис (`let`/`function`/`{}`) | Python | `for(let i=0;i<n;i++)` → `for i in range(0, n):` |
| `py2go/` | Python-подобный синтаксис | Go | `def` → `func`, `print()` → `fmt.Println()`, автогенерация `package main` |

> Название папки `c++2py` историческое — по фактическому направлению трансляции это Python → C++.

## Каждый транслятор состоит из

- `bison.y` — грамматика и правила генерации кода на целевом языке
- `flex.lex` — правила лексического анализа (токенизация, включая отслеживание отступов там, где это нужно)
- тестовый входной файл(ы) для проверки

## Сборка и запуск

Нужны установленные `flex` и `bison`:

```bash
# Ubuntu/Debian
sudo apt install flex bison

# Пример для py2go
cd py2go
bison -d bison.y
flex flex.lex
gcc bison.tab.c lex.yy.c -o py2go -lfl
./py2go < test_x.py
```

Аналогично для `c++2py` и `js2py`.

## Пример (py2go)

Вход (`test_x.py`):

```python
def sum_numbers(a, b):
    return a + b

x = 1
total = 0
while x == 1:
    if total == 0:
        total = sum_numbers(10, 20)
    print(total)
    x = 0
```

Выход:

```go
package main

import "fmt"

func sum_numbers(a int, b int) int {
    return a + b

    return 0
}

func main() {
x := 1
total := 0
for x == 1 {
if total == 0 {
total := sum_numbers(10, 20)
}
fmt.Println(total)
x := 0
}
}
```

## Лицензия

MIT
