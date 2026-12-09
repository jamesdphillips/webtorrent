# Incremental channel

The early [ICE](glossary.md#ice) controller fed fresh [DTLS](glossary.md#dtls) frames to a persistent [SCTP](glossary.md#sctp) reactor. Receive state survived between packets; earlier frames were not reparsed.

On 2026-11-20, Safari 27.2 received four binary bytes and returned 16 KiB. Native reassembly checked every byte and released its receive storage. Both agents selected matching IPv6 endpoints; the native peer exited zero on explicit stop. [Filtered proof](../ref/os-transport/safari-ice-incremental-proof.json).

The prototype admits one nomination per component and sends authenticated 400 replies for competitors, as permitted by [RFC 8445 section 7.3.1.5](../ref/os-transport/rfc8445.txt). Ordinary checks continue. That fixture failed DTLS with reversed processing.

That sender had one outstanding chunk. The [current runtime](rtc.md) has native sender/reset checks and [actual CLI/browser transfer proof](browser.md).
