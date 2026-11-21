# Torrent data channels

The [WebRTC](glossary.md#webrtc) runtime discovers peers through ws/wss trackers and supplies authenticated byte streams to the existing download and seed workers. [ICE](glossary.md#ice) selects host or relay paths; [DTLS](glossary.md#dtls) checks fingerprints, and [SCTP](glossary.md#sctp) carries general data channels, bounded queues, retransmission and shutdown.

Local native tests verify 40000 torrent bytes through an IPv6 relay reached over IPv4 [TURN](glossary.md#turn)/TCP. Those fixtures share codecs and do not prove independent browser, NAT or TURN interoperability. The earlier [Safari proof](browser.md) covers a smaller binary probe.

Live I-DATA is disabled. Its receive/send integration, weighted scheduling and reset handling remain deferred, along with ICE-TCP candidates, trusted TLS redirects and independent interoperability. No new C or public build command is required. [Source budget](modules.md) · [Remaining work](rtc-work.md) · [Checks](checks.md).
