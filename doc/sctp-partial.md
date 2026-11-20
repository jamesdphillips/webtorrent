# Partial reliability prototype

[WebRTC](glossary.md#webrtc) requires timed and retry-limited delivery. [FORWARD TSN](../ref/os-transport/rfc3758.txt) tells a receiver which data was abandoned.

The shared [SCTP](glossary.md#sctp) [sender](sctp-partial-api.md) and [receiver](sctp-forward.md) expire messages, count retries and reserve a terminal TSN for unfinished acknowledged prefixes. FORWARD/DATA share a timer; complete stranded messages survive.

Both-shell pairs pass all six modes, zero retries, zero/800 ms lifetimes, lost DATA/FORWARD and later 40000/65536-byte transfers. Omitted support falls back to reliable modes. [Runs](../ref/UPSTREAM).

Six [Safari loss cases](../ref/os-transport/safari-partial-proof.json) pass: IPv4 ordered/IPv6 unordered, retry and timed limits, plus acknowledged-prefix abandonment. Regular browser polling is required. [Reset](sctp-reset.md)/restart, [ICE](glossary.md#ice) traversal and WebTorrent discovery/CLI integration remain open. The reactor is private.
