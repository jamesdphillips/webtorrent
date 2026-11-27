# Numeric field checks

Load `lib/core/bytes.awk` before protocol modules. Its shared `uint(value, maximum)` returns true for a nonnegative integer no larger than the given bound. The caller chooses the bound for each field; clock limits remain distinct from sequence and byte limits.

This replaces seven identical internal helpers. It checks decoded numeric fields; parsers retain their own text-syntax rules. The tracker number parser still checks its input spelling before conversion. No new command or public library entry point is added.

`bytes_hex(bytes,start,count)` writes two characters per byte, `00` through `ff` (255). `hex_byte(text,offset)` reads one pair, accepting either letter case. Callers validate input and offsets.

The same file supplies byte reads/writes, checksums and unsigned 32-bit serial distance. [Frame construction](sctp-frame.md) · [Module dependencies](module-dependencies.md) · [Retry clocks](rto.md).
