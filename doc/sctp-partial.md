# Partial reliability prototype

[WebRTC](glossary.md#webrtc) requires timed and retry-limited message delivery. The [saved specification](../ref/os-transport/rfc3758.txt) defines FORWARD TSN: the sender tells a receiver which missing data it has abandoned. Complete stranded messages still need delivery.

The private receiver parses this control only after negotiation. It advances receipt through stored gaps, drops incomplete messages crossed by the skip and preserves complete ordered/unordered messages. It handles stream sequence wrap and stale controls without regressing state.

Both shells pass 151 assertions, including malformed-control rejection, TSN/stream wrap, a large serial jump and a full-cache fragmented discard that preserves another stream's message and restores credit. [Run records](../ref/UPSTREAM).

This receive primitive is isolated. Negotiation and sender abandonment are not yet connected to the reactor. Timed/retry-limited policies, stream reset and full integration remain open.
