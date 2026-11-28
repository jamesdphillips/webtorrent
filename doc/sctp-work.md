# SCTP profile work

The [WebRTC](glossary.md#webrtc) [baseline audit](../ref/os-transport/sctp-profile-audit.json) records `88a042f`. Local checks cover [path MTU](rtc-pmtu.md), [peer supervision](rtc-heartbeat.md) and [message limits](rtc-sdp.md).

- Reset is offered by default. Wire, reactor, adapter and both-shell [DTLS](glossary.md#dtls) transfers [pass](../ref/os-transport/reset-default-current-proof.json). Validate current browser behavior before promotion. [Checks](rtc-reset-pair.md).
- [SDP](glossary.md#sdp) [limits](rtc-sdp-update.md), [ports/zero](rtc-sdp-port.md) and [DTLS identities](rtc-sdp-identity.md) and [rejected media](rtc-sdp-media.md) have native checks.
- Repeat independent browser payload, reset/reuse and shutdown on the current runtime.

[Startup](sctp-capabilities.md), [weighted sending](rtc-sender.md) and [receive/reset](rtc-receive.md) have local checks. Optional general-purpose [SCTP](glossary.md#sctp) extensions are separate from this WebRTC profile. [ICE work](rtc-work.md).
