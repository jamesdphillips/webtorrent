# Incremental channel

The private [ICE](glossary.md#ice) controller now feeds fresh [DTLS](glossary.md#dtls) frames to a persistent [SCTP](glossary.md#sctp) reactor. Receive state survives between packets; earlier frames are not reparsed.

On 2026-11-20, Safari 27.2 received four binary bytes and returned 16 KiB. Native reassembly checked every byte and released its receive storage. Both agents selected matching IPv6 endpoints; the native peer exited zero on explicit stop. [Filtered proof](../ref/os-transport/safari-ice-incremental-proof.json).

The prototype admits one nomination per component and sends authenticated 400 replies for competitors, as permitted by [RFC 8445 section 7.3.1.5](../ref/os-transport/rfc8445.txt). Ordinary checks continue. Reversed processing still fails DTLS.

The sender has one outstanding chunk. [Active setup](sctp-association.md) has replay proof; [consent](ice-consent-live.md) has native-peer proof. Production integration, full associations and browser torrents remain pending.
