# SAFE Language Specification

Status: living specification. Only confirmed behavior is normative; unresolved details are listed separately.

## Runtime target

- CPU architecture: x86-64 (ordinary desktop/laptop computers).
- Assembler: NASM (confirmed).
- Operating systems: Windows and Linux (confirmed).
- Target CPU architecture: x86-64 (confirmed).
- Executable formats: PE64 for Windows and ELF64 for Linux (confirmed).
- Internal SAFE runtime convention: a documented platform-neutral register convention; OS-specific entry points adapt to the native ABI.
- Windows system boundary: x64 Windows ABI; Linux system boundary: x86-64 System V ABI. Core language routines must not call OS APIs directly.

## Core types and values

The currently defined types are:
- Number: one numeric type for whole and fractional numbers.
- Text.
- Boolean: `true` and `false`.
- There is no separate List variable type. List-like data is stored as comma-separated text and accessed through the list-view syntax below.
- `None` is used as a value in `var(None)`; its full type semantics are not yet defined.
- Number representation: IEEE 754 binary64 (double precision), confirmed.

String literals must be quoted with either double quotes or single quotes. An unquoted identifier is resolved as a name; an undefined name produces `NAMENOTFOUND`.

## Variables and memory

- Memory management is manual: the programmer is responsible for releasing allocated variable memory with `clean(name)`. The runtime does not automatically delete variables or silently collect unused variable memory.
- Fixed variable: `var name = value`.
- Mutable variable: `var.mut name = value`.
- A fixed variable declares the set of possible values using braces after its initial value, e.g. `var name = first_value{second_value, third_value}`. The runtime may size storage according to the largest permitted value.
- Two fixed variables with the same value share one memory instance.
- Mutable variables receive independent memory.
- Explicit cleanup: `clean(name)`.
- Variables are not automatically deleted.
- Variables created by `for index (...) var(None):` are automatically mutable.

## Operators

Arithmetic:
- `+`: addition; also concatenates text.
- `-`: subtraction.
- `*`: multiplication.
- `/`: division.
- `**`: exponentiation.
- `/:`: remainder.
- `%`: percentage of the right operand; e.g. `25 % 200` evaluates to 50.

Comparison:
- `==`: equal.
- `/=`: not equal.
- `>`, `<`, `>=`, `<=`: ordinary comparisons.

## Conditions and error indicator

- `if condition:` starts the conditional construct.
- `except condition:` is a special alternative-condition branch, not exception handling and not an ordinary `elif`.
- A final `except:` is the fallback branch.
- Two-condition behavior:
  - true, true => first `if` block.
  - false, true => the `except condition` block.
  - true, false => fallback `except:` block.
  - false, false => fallback `except:` block.
- Three-condition behavior:
  - all three true => first `if` block.
  - exactly two true => final fallback block.
  - only the second true => second condition's block.
  - only the third true => third condition's block.
  - other combinations => final fallback block.
- `errer` is a built-in variable that can be tested to check whether an error occurred. Its setting and clearing rules are not yet defined.

## Loops

- A normal loop uses `for name in values:` and iterates over values.
- A special variable-creation loop uses `for index (1,2,3) var(None):`. The values in parentheses identify variables to create; each starts at `None` and is mutable. Whether its body runs once or once per created variable remains unresolved.
- `while` uses the same `if` / `except` conditional structure and reevaluates its conditions each iteration.
- `bg:` starts a background loop that repeats its body continuously while the overall program runs.

## Code values and execution

- A text variable may contain source code.
- Referencing the variable by its name alone does not execute it.
- `{code}` executes the code stored in variable `code`.
- Errors from executed code are displayed but do not stop the overall program.
- Each code variable has its own internal `result` value. If the executed code assigns to that private `result`, that value is returned from execution.
- Conventional function declarations have not been defined; code variables can provide function-like behavior.

## Imports

- `var name = "path/or/name"` imports the referenced code as a regular code variable.
- The imported code can be executed with `{name}`.

## Comma-separated text / list view

- List-like values are stored in text, with commas separating values.
- `[variable]` produces a list view by splitting the text at commas.
- `(variable)` returns the original comma-separated text.
- A value containing a comma is quoted inside the text, using either single or double quotes.
- Example: `var fruits = "'Apple','Green, Banana','Orange'"`.
  - `[fruits]` has three values; the middle value is `Green, Banana`.
  - `(fruits)` returns the original text.
- Escaping, nested lists, empty fields, and whitespace normalization remain unresolved.

## Text operations

- Concatenation uses `+`.
- `#text#` returns the number of characters, including spaces; e.g. `#"Hello "#` is 6.
- `"part" in "whole"` returns whether the first text occurs in the second.
- `"part" where "whole"` returns all matching positions. Indexing base is not yet defined.
- Replacement syntax can replace all occurrences using a `for "old" in "text":` construct and can replace selected character positions using comma-separated position/value pairs. Both forms return a new text and do not mutate the original. Exact binding syntax is unresolved.
- `^"text"^` converts text to uppercase.
- `_"text"_` converts text to lowercase.

## Unresolved design decisions

1. Detailed Windows/Linux startup, I/O, and linker integration.
2. Numeric overflow, division-by-zero, and number formatting.
3. Exact semantics of fixed-variable allowed-value sets and reassignment.
4. The special variable-creation `for` loop's execution count and body semantics.
5. Generalization of multi-condition `except` behavior beyond the cases specified above.
6. How `errer` is set, reset, and scoped.
7. Code-variable parameters, outer-variable access, and behavior when private `result` is not assigned.
8. Import caching and path resolution.
9. String/list parsing edge cases, escaping, and indexing base.
10. Exact syntax for binding the result of text replacement.
11. Background-loop scheduling, shared-memory rules, and stopping behavior.
12. Exact low-level allocation strategy, allocation failure behavior, and ownership rules for shared fixed-variable storage.
