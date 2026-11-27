# TCP transport checkpoint

The private [ICE](glossary.md#ice)-TCP prototype connects owned sockets to checks, replies, consent and [DTLS](glossary.md#dtls)/[SCTP](glossary.md#sctp). TCP-only descriptions prevent UDP fallback. Local CLI checks verify v2 magnet metadata, hash layers, 40000 torrent bytes and graceful shutdown. Selected sockets must match consent and DTLS endpoints.

Receive admission uses validated association paths, including retained paths during restart. Direct TCP uses a 4096-byte SCTP budget without UDP probes. Failed connects can abort unbound checks; closed records retire after queued input drains.

The [proof](../ref/os-transport/ice-tcp-route-proof.json) pins code and limits. One parallel metadata assertion failed; its cause remains open. Production is unchanged. Full browser restart retention, concurrent controller instances, source reduction, IPv6 routing and independent interoperability still need work. [Gathering](ice-tcp-gather.md).
