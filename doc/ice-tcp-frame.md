# TCP frame writes

After `turn_stream_open` selects the [TCP](glossary.md#tcp) frame parser, `tcp_frame_send ADDRESS BODY` sends one [RFC 4571](../ref/os-transport/rfc4571.txt) frame. ADDRESS must match the stream peer. BODY may contain zero through 65535 bytes; oversized bodies and wrong peers fail before writing. The caller owns the writer and enforces [consent](glossary.md#consent).

The two-byte network length precedes the exact body. The shared stream writer splits that frame into at most 4096-byte native IPC records; IPC boundaries do not alter the wire frame. Null frames are valid and the reader discards them.

`dash test/tcp-frame-send.sh` checks fixed headers, binary bodies, null/max frames, IPC boundaries and rejection under both address families. `dash test/ice-tcp-wire.sh` runs both shells and the native active/passive loopback checks. Passive responses use fixed headers independently of the writer.
