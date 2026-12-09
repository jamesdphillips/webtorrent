# Live browser torrent fixtures

Safari 27.2 seeded 40000 binary bytes in two hash-checked pieces over [ICE](glossary.md#ice), [DTLS](glossary.md#dtls) and [SCTP](glossary.md#sctp). The historical native prototype used pipe dialing and supplied tasks.

[IPv4 proof](../ref/os-transport/safari-torrent-channel-proof.json) and [forced-IPv6 proof](../ref/os-transport/safari-torrent-channel-v6-proof.json) have both HAVE messages, matching endpoint ports and empty queues. Recorded jobs retire; the owned tab closes.

The IPv6 fixture polled Safari RPC and renewed consent beyond 77 seconds. Idle locked runs batched replies 21–29 seconds late, then expired consent, without recorded ring drops. The pause's cause is unproven.

That fixture bypasses CLI discovery. The [current runtime](rtc.md) has native discovery, sender, reset and partial-reliability checks; independent current Safari validation remains open. [Run records](../ref/UPSTREAM).

[Native seeding](browser-seed.md).
