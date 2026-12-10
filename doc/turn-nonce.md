# TURN nonce bytes

[TURN](glossary.md#turn) `NONCE` is an opaque server token. It is not an [OpaqueString](glossary.md#opaquestring) credential and is never normalized, trimmed or unescaped.

[RFC 8489 §14.10](../ref/os-transport/rfc8489.txt) requires quoted-text syntax without surrounding quotes and fewer than 128 raw [UTF-8](glossary.md#utf-8) scalar values. [RFC 3261 §25.1](../ref/os-transport/rfc3261.txt) supplies that grammar: quoted ASCII pairs, non-ASCII text and [LWS](glossary.md#lws) are preserved. Escaped ASCII controls can be valid; applying the credential no-controls rule would reject them.

Invalid UTF-8, bare ASCII controls outside whitespace, unescaped quotes, trailing backslashes, escaped line breaks and malformed folding fail before fields/key work. Attribute padding cannot complete a fold. Raw scalars count before any quote interpretation; accepted bytes are echoed exactly.

[Models](../test/turn-text.sh) cover both shells and 127/128-scalar boundaries. No NAT proof.
