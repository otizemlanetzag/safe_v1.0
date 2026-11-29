# SAFE lexer test vectors

These vectors define expected tokenization for the first lexer milestone. They are fixtures/specifications; an automated test runner has not yet been added.

## Arithmetic
Input: `7 + 2 ** 3 /: 4 % 25`
Expected kinds: NUMBER, PLUS, NUMBER, POWER, NUMBER, SLASH, REMAINDER, NUMBER, PERCENT, NUMBER, EOF

## Comparisons
Input: `a == b /= c >= d <= e > f < g`
Expected kinds: IDENTIFIER, EQUAL, IDENTIFIER, NOT_EQUAL, IDENTIFIER, GREATER_EQ, IDENTIFIER, LESS_EQ, IDENTIFIER, GREATER, IDENTIFIER, LESS, IDENTIFIER, EOF

## Strings and lines
Input:
```safe
var greeting = "Hello"
_"WORLD"_
```
Expected: identifiers and punctuation, STRING, NEWLINE, underscore-prefixed lowercase operator tokens as currently lexed only as identifiers/punctuation pending lexer refinement.

## Errors
- An unterminated single- or double-quoted string returns ERR_UNTERMINATED_STRING.
- An unsupported byte returns ERR_INVALID_CHARACTER.
- An output array that is too small returns ERR_TOKEN_CAPACITY.

## Assignment versus equality
Input: `var total = 10 == 10`
Expected kinds: IDENTIFIER, IDENTIFIER, ASSIGN, NUMBER, EQUAL, NUMBER, EOF
