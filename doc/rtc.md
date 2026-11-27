# Torrent data channels

The [WebRTC](glossary.md#webrtc) runtime discovers peers through ws/wss trackers and supplies authenticated byte streams to download and seed workers. [ICE](glossary.md#ice) selects host or relay paths; [DTLS](glossary.md#dtls) checks fingerprints, and [SCTP](glossary.md#sctp) carries general data channels, bounded queues, retransmission and shutdown.

Local native tests verify 40000 bytes through an IPv6 relay reached over IPv4 [TURN](glossary.md#turn)/TCP. These fixtures do not prove independent browser, [NAT](glossary.md#nat) or TURN interoperability. [Concurrent CLI seeding](browser-seed.md) has checks in both shells. Older Safari evidence is separate.

[Interleaving](sctp-capabilities.md) defaults to I-DATA with DATA fallback. The [TCP path](ice-tcp-route.md) has restart and concurrent CLI checks. Trusted [TLS](glossary.md#tls) redirects and current independent interoperability remain. [Source budget](modules.md) · [Remaining work](rtc-work.md) · [Checks](checks.md).
