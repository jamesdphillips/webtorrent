# SCTP frame construction

`sctp_frame(bytes, source, destination, tag, type, length)` validates numeric header fields, clears the output array, and builds one zero-filled [SCTP](glossary.md#sctp) chunk with four-byte padding. Length includes the chunk header and excludes packet headers and padding. The result is the padded packet size, or zero for invalid input. INIT uses verification tag zero; other types use the supplied tag.

Core `array_clear` removes every byte/state entry without changing a caller's loop variables. Frame and channel codecs share it.

Fill flags and chunk fields, then call `sctp_checksum` once. The frame helper does not compute a checksum. Callers enforce message-specific constraints, including positive association tags for DATA and valid transmission numbers.

INIT, DATA/I-DATA, SACK, partial-reliability controls, shutdown, cookie acknowledgements and errors share this builder. [Numeric fields](number-fields.md) · [Checks](checks.md).
