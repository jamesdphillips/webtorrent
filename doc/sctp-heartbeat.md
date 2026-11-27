# Heartbeat and PAD encoding

[SCTP](glossary.md#sctp) codec `sctp_heartbeat(out, source, dest, tag, stamp, serial, size)` emits a 32-byte heartbeat with optional PAD. The size must be a multiple of four, from 32 through 4096. It counts SCTP bytes; callers must account for [DTLS](glossary.md#dtls), [UDP](glossary.md#udp) and network headers before probing. [RFC 4821 §5.1](../ref/os-transport/rfc4821.txt).

The heartbeat retains an opaque 53-bit timestamp and 32-bit serial. Invalid arguments leave output intact. The ordinary reactor uses size 32; its bytes match a captured legacy packet. [RFC 4820](../ref/os-transport/rfc4820.txt) defines PAD. Receiver checks discard PAD and handle a following heartbeat.

`dash test/sctp-heartbeat.sh` checks encoding and bounds. [Evidence](../ref/os-transport/pad-codec-proof.json) · [Fixture teardown](../ref/os-transport/heartbeat-close-barrier-proof.json).

This is wire encoding. Probe scheduling, path state, size choice and recovery remain [open](rtc-pmtu.md).
