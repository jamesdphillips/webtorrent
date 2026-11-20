# Partial reliability prototype

[WebRTC](glossary.md#webrtc) requires timed and retry-limited message delivery. The [saved specification](../ref/os-transport/rfc3758.txt) defines FORWARD TSN: the sender tells a receiver which missing data it has abandoned. Complete stranded messages still need delivery.

The private [SCTP](glossary.md#sctp) reactor binds negotiated support into its signed cookie. It expires messages, counts retries and reserves a skipped terminal TSN for unfinished acknowledged prefixes. FORWARD/DATA share a timer; complete stranded messages survive.

Both-shell reactor pairs pass all six modes, zero retries, zero/800 ms lifetimes, lost DATA/FORWARD and later 40000/65536-byte transfers. Omitted support falls back to reliable modes. Core, buffer, cancellation and replay checks pass. [Runs](../ref/UPSTREAM).

Browser PR proof, reset/restart, [ICE](glossary.md#ice) traversal and WebTorrent discovery/CLI integration remain open. The reactor is private.
