# Torrent data channels

The [WebRTC](glossary.md#webrtc) runtime discovers peers through ws/wss trackers and supplies authenticated byte streams to download and seed workers. [ICE](glossary.md#ice) selects host or relay paths; [DTLS](glossary.md#dtls) checks fingerprints; [SCTP](glossary.md#sctp) carries channels, bounded queues, retransmission and shutdown.

[Actual Safari transfers](browser.md) verify metadata and 40000 payload bytes in both directions, IPv4/dash and IPv6/system shell. [Concurrent CLI seeding](browser-seed.md) has separate checks.

Native fixtures also verify IPv6 relay transfers reached over IPv4 [TURN](glossary.md#turn)/TCP. These do not prove public [NAT](glossary.md#nat) or TURN interoperability.

[I-DATA](sctp-capabilities.md) has DATA fallback. The [TCP path](ice-tcp-route.md) has restart and concurrent CLI checks; [TLS redirects](turn-tls.md) pass loopback checks. [Source budget](modules.md) · [Remaining work](rtc-work.md) · [Checks](checks.md).
