# Stream reset prototype

[WebRTC](glossary.md#webrtc) closes channels through [SCTP](glossary.md#sctp) stream reset. [Reset rules](../ref/os-transport/rfc6525.txt) · [Startup support](../ref/os-transport/rfc5061.txt).

The reactor signs negotiated reset and partial-reliability bits in its cookie. It drains accepted sends, exchanges resets and queues one close notice before reuse. Reset denial or timeout aborts the association.

The [shared receive cache](sctp-defer.md) holds post-boundary DATA and counts it toward credit. Full inboxes delay close notices; later stream data stays hidden. Duplicate controls cannot reset a reused channel again.

Both shells pass core, timed-message and full-inbox checks. [Safari IPv4/IPv6 proof](../ref/os-transport/safari-reset-proof.json) verifies closing by both peers and SID 1 reuse. [Runs](../ref/UPSTREAM).

`CHANNEL_STREAM_RESET=yes` is opt-in. [Reactor](rtc-reset-pair.md) and [stream](rtc-stream-reset.md) checks cover close/reuse; default/browser checks remain.
