# TCP transport checkpoint

The private [ICE](glossary.md#ice)-TCP prototype connects owned sockets to checks, replies, consent and [DTLS](glossary.md#dtls)/[SCTP](glossary.md#sctp). TCP-only descriptions prevent UDP fallback. Local CLI checks verify v2 magnet metadata, hash layers, 40000 torrent bytes and graceful shutdown. Selected sockets must match consent and DTLS endpoints.

Receive admission uses validated association paths, including retained paths during restart. Direct TCP uses a 4096-byte SCTP budget without UDP probes. Failed connects can abort unbound checks; closed records retire after queued input drains.

The [route proof](../ref/os-transport/ice-tcp-route-proof.json) records an earlier parallel failure. Later [reduction checks](../ref/os-transport/ice-tcp-clean-proof.json) pass metadata and payload transfer with the polling fix. TCP stays private. Browser restart, concurrent instances, mixed carriers, IPv6 routing and independent interoperability need work. [Gathering](ice-tcp-gather.md).
