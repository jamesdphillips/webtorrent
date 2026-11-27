# TCP listener gathering

The private [TCP](glossary.md#tcp) gatherer adds virtual active candidates on port 9 and passive candidates on real bound listeners. Candidate IDs follow existing UDP bases. Restart snapshots track listeners and skip virtual candidates.

Each listener bounds live and unacknowledged connection records at 32. Connections accept concurrently; the controller must acknowledge closed records before their slots reopen. Unauthenticated owners expire after 39500 ms by default. Selected connections still need consent.

[Checks](../ref/os-transport/ice-tcp-gather-proof.json) cover owned IPv4/IPv6 loopback, both shells, two simultaneous owners, capacity, EOF, reuse and expiry. Mixed gathering stubs UDP workers because production host rules exclude loopback. Production is unchanged; connection dispatch, DTLS/SCTP routing, concurrent controller instances and source reductions remain. [SDP checks](ice-tcp-sdp.md).
