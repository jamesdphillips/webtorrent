# Stream reset prototype

[WebRTC](glossary.md#webrtc) closes channels through [SCTP](glossary.md#sctp) stream reset. [RFC 6525](../ref/os-transport/rfc6525.txt) defines RE-CONFIG; [RFC 5061](../ref/os-transport/rfc5061.txt) defines its startup support parameter.

The private reactor signs negotiated reset and partial-reliability bits in its cookie. It drains accepted sends, exchanges resets and queues one close notice before reuse. Reset denial or timeout aborts the association.

The [shared receive cache](sctp-defer.md) holds post-boundary DATA and counts it toward credit. Full inboxes delay close notices; later stream data stays hidden. Duplicate controls cannot reset a reused channel again.

Both shells pass core, timed-message and full-inbox checks. Private peer pairs close/reuse two generations through lost/duplicate controls and verify binary payloads. [Runs](../ref/UPSTREAM).

Private opt-in: `CHANNEL_STREAM_RESET=yes`. Safari close/reuse, restart/shutdown and public CLI integration remain open.
