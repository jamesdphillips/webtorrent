# SCTP profile work

The [WebRTC](glossary.md#webrtc) [baseline audit](../ref/os-transport/sctp-profile-audit.json) records `88a042f`. Later local checks cover [path MTU](rtc-pmtu.md), [peer supervision](rtc-heartbeat.md) and [message limits](rtc-sdp.md).

- Reset is offered by default. Wire, reactor, stream-adapter and current both-shell [DTLS](glossary.md#dtls) transfers [pass](../ref/os-transport/reset-default-current-proof.json). Validate current browser behavior before promotion. [Checks](rtc-reset-pair.md).
- [SDP](glossary.md#sdp) limits support [ordinary and restart updates](rtc-sdp-update.md). New ports/identities remain.
- Repeat independent browser payload, reset/reuse and shutdown on the current runtime.

[Startup](sctp-capabilities.md), [weighted sending](rtc-sender.md) and [receive/reset](rtc-receive.md) have local checks. They do not prove the full profile. Optional general-purpose [SCTP](glossary.md#sctp) extensions are separate from this WebRTC profile. [ICE work](rtc-work.md).
