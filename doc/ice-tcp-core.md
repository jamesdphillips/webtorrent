# TCP checklist prototype

The private [ICE](glossary.md#ice) model separates [UDP](glossary.md#udp) and [TCP](glossary.md#tcp) roles in candidate, pair and learned-address keys. Checks bind to actual endpoints and owned connections. Reliable checks send once; retained connections can validate matching candidates across restart.

The [proof](../ref/os-transport/ice-tcp-core-proof.json) pins private files and base. Both shells pass 184 TCP and 3007 existing ICE assertions each. These are file-only checks. The CLI does not load the prototype and still offers UDP candidates.

Before promotion: handle loss and fresh reconnect checks; bind [consent](glossary.md#consent), routing and [DTLS](glossary.md#dtls) to connections; integrate [SDP](glossary.md#sdp) and socket owners; prove live transfers; reduce source under quota. [Stream boundary](ice-tcp-stream.md) · [Wire writes](ice-tcp-frame.md) · [RFC 6544](../ref/os-transport/rfc6544.txt).
