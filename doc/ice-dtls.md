# Selected-path channel proof

The [ICE](glossary.md#ice) [prototype](glossary.md#prototype) now carries [DTLS](glossary.md#dtls) over its nominated socket into the existing limited [SCTP](glossary.md#sctp) test channel. Safari 27.2 received four binary bytes and replied with 16 KiB; the native side checked every reassembled byte. [Browser stats](../ref/os-transport/safari-ice-dtls-proof.json).

A forced IPv6 run also passed, using a local STUN fixture to gather the browser candidate. Both selected endpoints were IPv6. This proves a local path, not traversal across networks. [Stats](../ref/os-transport/safari-ice-dtls-v6-proof.json).

A wrong browser certificate fingerprint produced no plaintext. Owner-death checks retired the DTLS helper and socket actors. [Rejection](../ref/os-transport/safari-ice-dtls-reject-proof.json).

Production controller, consent, relays, signaling, full SCTP and browser torrent transfers remain unfinished. [Earlier ICE evidence](ice-proof.md).
