# Live browser torrent fixture

The private prototype downloads 40000 binary bytes in two hash-checked pieces from Safari 27.2 over [ICE](glossary.md#ice), [DTLS](glossary.md#dtls) and [SCTP](glossary.md#sctp). Safari runs a small v1 seeder fixture; the native transfer loop uses pipe dialing and supplied tasks. This does not run CLI discovery or a full WebTorrent client.

The IPv4 run ends with both HAVE messages, matching endpoint ports and empty queues. Recorded native jobs retire and the owned Safari tab closes. [Filtered proof](../ref/os-transport/safari-torrent-channel-proof.json) separates completion from ICE failure after native shutdown.

Forced IPv6 now learns its first usable remote through authenticated checks when mDNS resolution leaves no pair. It establishes the channel but loses consent during payload transfer; that failure remains open. Full sender behavior, reset, partial reliability and production integration also remain pending. [Run records](../ref/UPSTREAM).
