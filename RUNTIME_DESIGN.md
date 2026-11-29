# SAFE Runtime Design

## Confirmed targets
- CPU: x86-64.
- Assembler: NASM.
- Operating systems: Windows and Linux.
- Executable formats: PE32+ (PE64) on Windows; ELF64 on Linux.
- Number representation: IEEE 754 binary64.
- Memory policy: explicit/manual cleanup; no automatic garbage collector.

## Architecture
The implementation is split into:
1. A platform-neutral language core written in NASM.
2. A Windows platform layer for process startup, console/file I/O, and OS services.
3. A Linux platform layer for process startup, console/file I/O, and OS services.
4. A shared test corpus for lexer, parser, runtime, and language behavior.

The language core must not issue operating-system syscalls directly. Platform adapters provide the required services.

## Internal calling convention
Core routines use a private register convention to avoid coupling language logic to either operating system ABI:
- Arguments are documented per routine.
- Return values are documented per routine.
- Callee-saved registers are preserved by each routine.
- OS entry-point adapters translate native ABI arguments to the internal convention.

The first lexer routine uses:
- RDI = pointer to source bytes.
- RSI = source byte length.
- RDX = pointer to caller-provided token array.
- RCX = token-array capacity in entries.
- RAX = number of tokens written on success.
- Negative RAX = error code.

## Token representation
Each token occupies 16 bytes:
- +0: kind (32-bit unsigned).
- +4: source byte offset (32-bit unsigned).
- +8: source byte length (32-bit unsigned).
- +12: reserved (32-bit, zero).

The lexer does not allocate memory. The caller supplies the token array, consistent with SAFE's manual memory policy.

## Initial implementation order
1. Lexer/tokenizer.
2. Parser and syntax diagnostics.
3. Runtime value representation and explicit allocation/cleanup.
4. Expression evaluator.
5. Statements and control flow.
6. Platform adapters and executable entry points.
7. Imports, code-valued text, and background loops after their edge cases are specified.

## Current implementation boundary
The initial lexer recognizes ASCII identifiers, decimal number literals, quoted text literals, whitespace/newlines, delimiters, and the operators currently defined in SAFE_SPEC.md. It preserves source offsets and lengths; it does not yet parse or execute SAFE programs.
