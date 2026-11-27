# Stream reset prototype

[WebRTC](glossary.md#webrtc) closes channels through [SCTP](glossary.md#sctp) stream reset. [Reset rules](../ref/os-transport/rfc6525.txt) · [Startup support](../ref/os-transport/rfc5061.txt).

The reactor signs negotiated reset and partial-reliability bits in its cookie. It drains accepted sends, exchanges resets and queues one close notice before reuse. Reset denial or timeout aborts the association.

The [shared receive cache](sctp-defer.md) holds post-boundary DATA and counts it toward credit. Full inboxes delay close notices; later stream data stays hidden. Duplicate controls cannot reset a reused channel again.

Both shells pass core, timed-message and full-inbox checks. [Safari IPv4/IPv6 proof](../ref/os-transport/safari-reset-proof.json) verifies closing by both peers and SID 1 reuse. [Runs](../ref/UPSTREAM).

Reset is on by default; `CHANNEL_STREAM_RESET=no` opts out. [Reactor](rtc-reset-pair.md) · [Stream](rtc-stream-reset.md). Current browser checks remain.
