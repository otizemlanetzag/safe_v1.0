; SAFE x86-64 lexer — NASM
; Platform-neutral core routine. No OS calls and no memory allocation.
;
; Internal call:
;   RDI = source pointer
;   RSI = source length in bytes
;   RDX = output token array (16-byte entries)
;   RCX = output capacity in entries
;   RAX = token count, or negative error code
;
; Token entry:
;   +0 dword kind, +4 dword byte offset, +8 dword byte length, +12 dword reserved
;
; Token kinds
%define TOK_EOF          0
%define TOK_IDENTIFIER   1
%define TOK_NUMBER       2
%define TOK_STRING       3
%define TOK_NEWLINE      4
%define TOK_PLUS         5
%define TOK_MINUS        6
%define TOK_STAR         7
%define TOK_POWER        8
%define TOK_SLASH        9
%define TOK_REMAINDER   10
%define TOK_PERCENT     11
%define TOK_ASSIGN      12
%define TOK_EQUAL       31
%define TOK_NOT_EQUAL   13
%define TOK_GREATER     14
%define TOK_LESS        15
%define TOK_GREATER_EQ  16
%define TOK_LESS_EQ     17
%define TOK_COLON       18
%define TOK_COMMA       19
%define TOK_DOT         20
%define TOK_LPAREN      21
%define TOK_RPAREN      22
%define TOK_LBRACKET    23
%define TOK_RBRACKET    24
%define TOK_LBRACE      25
%define TOK_RBRACE      26
%define TOK_HASH        27
%define TOK_CARET       28
%define TOK_UNDERSCORE  29
%define TOK_ERROR       30

%define ERR_TOKEN_CAPACITY -1
%define ERR_UNTERMINATED_STRING -2
%define ERR_INVALID_CHARACTER -3
%define ERR_SOURCE_TOO_LARGE -4

section .text
global safe_lex

; Macro emits a token from [r8, r9), kind in eax.
%macro EMIT_TOKEN 1
    cmp r11, rcx
    jae .capacity_error
    lea rax, [rdx + r11*8]
    lea rax, [rax + r11*8]
    mov dword [rax + 0], %1
    mov dword [rax + 4], r8d
    mov eax, r9d
    sub eax, r8d
    mov dword [rax + 8], eax
    mov dword [rax + 12], 0
    inc r11
%endmacro

safe_lex:
    ; Preserve private-convention callee-saved registers used here.
    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi                ; source
    mov r13, rsi                ; source length
    mov r14, rdx                ; token output
    mov r15, rcx                ; token capacity
    xor r11, r11                ; token count
    xor ebx, ebx                ; source index

    mov eax, r13d
    cmp r13, rax
    jne .source_too_large

.scan:
    cmp rbx, r13
    jae .emit_eof

    movzx eax, byte [r12 + rbx]

    ; Ignore horizontal whitespace; preserve newline tokens.
    cmp al, ' '
    je .skip_one
    cmp al, 9
    je .skip_one
    cmp al, 13
    je .skip_one
    cmp al, 10
    je .newline

    ; Identifier: ASCII letters, digits after first, and underscore.
    cmp al, 'A'
    jb .check_lower_ident
    cmp al, 'Z'
    jbe .identifier
.check_lower_ident:
    cmp al, 'a'
    jb .check_underscore
    cmp al, 'z'
    jbe .identifier
.check_underscore:
    cmp al, '_'
    je .underscore_check
    cmp al, '0'
    jb .check_number
    cmp al, '9'
    jbe .number

.underscore_check:
    ; A lone underscore is the lowercase operator delimiter; otherwise it
    ; remains valid as part of an identifier.
    lea rax, [rbx + 1]
    cmp rax, r13
    jae .underscore_token
    movzx eax, byte [r12 + rax]
    cmp al, 'A'
    jb .underscore_lower
    cmp al, 'Z'
    jbe .identifier
.underscore_lower:
    cmp al, 'a'
    jb .underscore_digit
    cmp al, 'z'
    jbe .identifier
.underscore_digit:
    cmp al, '0'
    jb .underscore_next
    cmp al, '9'
    jbe .identifier
.underscore_next:
    cmp al, '_'
    je .identifier
.underscore_token:
    mov r8d, ebx
    inc rbx
    mov r9d, ebx
    EMIT_TOKEN TOK_UNDERSCORE
    jmp .scan

.check_number:
    cmp al, '"'
    je .double_string
    cmp al, "'"
    je .single_string

    ; Two-character operators.
    cmp al, '*'
    je .star
    cmp al, '/'
    je .slash
    cmp al, '>'
    je .greater
    cmp al, '<'
    je .less
    cmp al, '='
    je .equal

    ; Single-character punctuation/operators.
    mov r8d, ebx
    mov r9d, ebx
    inc r9d
    inc ebx
    cmp al, '+'
    je .tok_plus
    cmp al, '-'
    je .tok_minus
    cmp al, '%'
    je .tok_percent
    cmp al, ':'
    je .tok_colon
    cmp al, ','
    je .tok_comma
    cmp al, '.'
    je .tok_dot
    cmp al, '('
    je .tok_lparen
    cmp al, ')'
    je .tok_rparen
    cmp al, '['
    je .tok_lbracket
    cmp al, ']'
    je .tok_rbracket
    cmp al, '{'
    je .tok_lbrace
    cmp al, '}'
    je .tok_rbrace
    cmp al, '#'
    je .tok_hash
    cmp al, '^'
    je .tok_caret
    ; '_' begins an identifier in the generic rule; standalone underscore
    ; is also emitted as TOK_UNDERSCORE by the dedicated branch below.
    jmp .invalid_character

.skip_one:
    inc rbx
    jmp .scan

.newline:
    mov r8d, ebx
    mov r9d, ebx
    inc r9d
    inc ebx
    EMIT_TOKEN TOK_NEWLINE
    jmp .scan

.identifier:
    mov r8d, ebx
    inc rbx
.ident_loop:
    cmp rbx, r13
    jae .ident_done
    movzx eax, byte [r12 + rbx]
    cmp al, 'A'
    jb .ident_lower
    cmp al, 'Z'
    jbe .ident_advance
.ident_lower:
    cmp al, 'a'
    jb .ident_digit
    cmp al, 'z'
    jbe .ident_advance
.ident_digit:
    cmp al, '0'
    jb .ident_underscore
    cmp al, '9'
    jbe .ident_advance
.ident_underscore:
    cmp al, '_'
    jne .ident_done
.ident_advance:
    inc rbx
    jmp .ident_loop
.ident_done:
    mov r9d, ebx
    EMIT_TOKEN TOK_IDENTIFIER
    jmp .scan

.number:
    mov r8d, ebx
    xor r10d, r10d             ; decimal point already seen?
    inc rbx
.num_digits:
    cmp rbx, r13
    jae .number_done
    movzx eax, byte [r12 + rbx]
    cmp al, '0'
    jb .number_decimal
    cmp al, '9'
    jbe .num_advance
.number_decimal:
    cmp al, '.'
    jne .number_done
    cmp r10d, 0
    jne .number_done
    ; Permit one decimal point, only when followed by a digit.
    lea rax, [rbx + 1]
    cmp rax, r13
    jae .number_done
    movzx eax, byte [r12 + rax]
    cmp al, '0'
    jb .number_done
    cmp al, '9'
    ja .number_done
    mov r10d, 1
    inc rbx
    jmp .num_digits
.num_advance:
    inc rbx
    jmp .num_digits
.number_done:
    mov r9d, ebx
    EMIT_TOKEN TOK_NUMBER
    jmp .scan

.double_string:
    mov r8d, ebx
    mov al, '"'
    jmp .string_start
.single_string:
    mov r8d, ebx
    mov al, "'"
.string_start:
    mov r10b, al
    inc rbx
.string_loop:
    cmp rbx, r13
    jae .unterminated_string
    mov al, [r12 + rbx]
    cmp al, 92                  ; backslash escape: skip next byte
    jne .string_check_end
    add rbx, 2
    jmp .string_loop
.string_check_end:
    cmp al, r10b
    je .string_done
    inc rbx
    jmp .string_loop
.string_done:
    inc rbx
    mov r9d, ebx
    EMIT_TOKEN TOK_STRING
    jmp .scan

.star:
    mov r8d, ebx
    inc rbx
    cmp rbx, r13
    jae .star_single
    cmp byte [r12 + rbx], '*'
    jne .star_single
    inc rbx
    mov r9d, ebx
    EMIT_TOKEN TOK_POWER
    jmp .scan
.star_single:
    mov r9d, ebx
    EMIT_TOKEN TOK_STAR
    jmp .scan

.slash:
    mov r8d, ebx
    inc rbx
    cmp rbx, r13
    jae .slash_single
    cmp byte [r12 + rbx], '='
    je .slash_not_equal
    cmp byte [r12 + rbx], ':'
    je .slash_remainder
    jmp .slash_single
.slash_not_equal:
    inc rbx
    mov r9d, ebx
    EMIT_TOKEN TOK_NOT_EQUAL
    jmp .scan
.slash_remainder:
    inc rbx
    mov r9d, ebx
    EMIT_TOKEN TOK_REMAINDER
    jmp .scan
.slash_single:
    mov r9d, ebx
    EMIT_TOKEN TOK_SLASH
    jmp .scan

.greater:
    mov r8d, ebx
    inc rbx
    cmp rbx, r13
    jae .greater_single
    cmp byte [r12 + rbx], '='
    jne .greater_single
    inc rbx
    mov r9d, ebx
    EMIT_TOKEN TOK_GREATER_EQ
    jmp .scan
.greater_single:
    mov r9d, ebx
    EMIT_TOKEN TOK_GREATER
    jmp .scan

.less:
    mov r8d, ebx
    inc rbx
    cmp rbx, r13
    jae .less_single
    cmp byte [r12 + rbx], '='
    jne .less_single
    inc rbx
    mov r9d, ebx
    EMIT_TOKEN TOK_LESS_EQ
    jmp .scan
.less_single:
    mov r9d, ebx
    EMIT_TOKEN TOK_LESS
    jmp .scan

.equal:
    mov r8d, ebx
    inc rbx
    cmp rbx, r13
    jae .assign_single
    cmp byte [r12 + rbx], '='
    jne .assign_single
    inc rbx
    mov r9d, ebx
    EMIT_TOKEN TOK_EQUAL
    jmp .scan
.assign_single:
    mov r9d, ebx
    EMIT_TOKEN TOK_ASSIGN
    jmp .scan

.tok_plus:      EMIT_TOKEN TOK_PLUS
                jmp .scan
.tok_minus:     EMIT_TOKEN TOK_MINUS
                jmp .scan
.tok_percent:   EMIT_TOKEN TOK_PERCENT
                jmp .scan
.tok_colon:     EMIT_TOKEN TOK_COLON
                jmp .scan
.tok_comma:     EMIT_TOKEN TOK_COMMA
                jmp .scan
.tok_dot:       EMIT_TOKEN TOK_DOT
                jmp .scan
.tok_lparen:    EMIT_TOKEN TOK_LPAREN
                jmp .scan
.tok_rparen:    EMIT_TOKEN TOK_RPAREN
                jmp .scan
.tok_lbracket:  EMIT_TOKEN TOK_LBRACKET
                jmp .scan
.tok_rbracket:  EMIT_TOKEN TOK_RBRACKET
                jmp .scan
.tok_lbrace:    EMIT_TOKEN TOK_LBRACE
                jmp .scan
.tok_rbrace:    EMIT_TOKEN TOK_RBRACE
                jmp .scan
.tok_hash:      EMIT_TOKEN TOK_HASH
                jmp .scan
.tok_caret:     EMIT_TOKEN TOK_CARET
                jmp .scan

.emit_eof:
    mov r8d, ebx
    mov r9d, ebx
    EMIT_TOKEN TOK_EOF
    mov rax, r11
    jmp .return

.capacity_error:
    mov rax, ERR_TOKEN_CAPACITY
    jmp .return
.unterminated_string:
    mov rax, ERR_UNTERMINATED_STRING
    jmp .return
.invalid_character:
    mov rax, ERR_INVALID_CHARACTER
    jmp .return
.source_too_large:
    mov rax, ERR_SOURCE_TOO_LARGE
.return:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx
    ret
