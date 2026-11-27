# SCTP profile work

[WebRTC](glossary.md#webrtc) [baseline audit](../ref/os-transport/sctp-profile-audit.json): `88a042f`. Work remains:

- Reset is offered by default. Validate native startup/shutdown and current browser behavior before promotion. [Reactor pair](rtc-reset-pair.md).
- Add [path MTU](glossary.md#path-mtu) probes required by [RFC 8831 §5](../ref/os-transport/rfc8831.txt). [Carrier findings](rtc-pmtu.md); fixed fragments and zero-window probes do not implement it.
- Support later [SDP](glossary.md#sdp) attribute changes. [Idle probes](rtc-heartbeat.md) have local checks. [Initial ports and limits](rtc-sdp.md) work.
- Repeat independent browser transfers, reset/reuse and shutdown on the current runtime.

[Startup](sctp-capabilities.md), [weighted sending](rtc-sender.md) and [receive/reset](rtc-receive.md) have local checks. These do not prove the full profile. Optional general-purpose [SCTP](glossary.md#sctp) extensions are separate from this WebRTC profile. [ICE work](rtc-work.md).
