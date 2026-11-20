# Live browser torrent fixtures

The private prototype downloads 40000 binary bytes in two hash-checked pieces from Safari 27.2 over [ICE](glossary.md#ice), [DTLS](glossary.md#dtls) and [SCTP](glossary.md#sctp). Safari runs a v1 seeder fixture; the native transfer loop uses pipe dialing and supplied tasks.

[IPv4 proof](../ref/os-transport/safari-torrent-channel-proof.json) and [forced-IPv6 proof](../ref/os-transport/safari-torrent-channel-v6-proof.json) have both HAVE messages, matching endpoint ports and empty queues. Recorded jobs retire; the owned tab closes.

The IPv6 run polls Safari RPC regularly and renews consent beyond 77 seconds. Idle locked runs batch replies 21–29 seconds late, with no recorded ring drops, then expire consent. Polling correlates with success; the pause's cause is unproven. Consent rules stay intact.

CLI discovery, full WebTorrent peers, sender/congestion, reset and partial reliability remain pending. [Run records](../ref/UPSTREAM).

[Native seeding](browser-seed.md).
