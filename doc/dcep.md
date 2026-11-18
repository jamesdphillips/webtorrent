# Channel setup

`lib/sctp/dcep.awk` decodes reliable, ordered [DCEP](glossary.md#dcep) OPEN messages. Load byte helpers and `lib/core/utf8.awk` first. The decoder checks message length, stream role parity, and UTF-8 labels/protocol strings. Reliable-channel reliability fields are ignored as required. Other channel modes are unsupported.

`dash test/dcep.sh` covers role parity, empty labels, malformed lengths, surrogate encodings, overlong encodings, and Unicode limits. The [Safari probe](browser-check.md) uses `createDataChannel('probe')`, receives OPEN on an odd stream, and sends an ordered ACK with protocol ID 50 before binary data. No ID is set in advance.

This is a codec and one-channel proof, not a full channel manager. Used-stream tracking, stream reset on invalid opens or closure, partial reliability, and SCTP retransmission remain pending. [Wire rules](../ref/os-transport/rfc8832.txt).
