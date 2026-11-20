# Partial reliability prototype

[WebRTC](glossary.md#webrtc) requires timed and retry-limited message delivery. The [saved specification](../ref/os-transport/rfc3758.txt) defines FORWARD TSN: the sender tells a receiver which missing data it has abandoned. Complete stranded messages still need delivery.

The private sender expires queued messages, counts fast/timer retries and abandons whole messages without granting congestion credit. An unfinished acknowledged prefix reserves a skipped terminal TSN. FORWARD and DATA share a retry timer. The receiver drops partial messages while preserving complete stranded messages.

Both shells pass 386 sender and 151 receiver assertions, plus reliable-sender regressions. Cases cover lost control, a full sender ring, prefix expiration, wrap, malformed ACKs and full-cache discard. [Runs](../ref/UPSTREAM).

These primitives remain isolated. Peer negotiation, channel/browser policy integration, stream reset and full CLI integration remain open.
