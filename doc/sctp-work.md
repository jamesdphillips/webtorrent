# SCTP profile work

[WebRTC](glossary.md#webrtc) has more requirements. The [source audit](../ref/os-transport/sctp-profile-audit.json) pins revision `88a042f` and records these remaining checks:

- Reset works with an explicit opt-in. Enable it by default after native startup/shutdown and browser checks. [Reactor pair](rtc-reset-pair.md).
- Add [path MTU](glossary.md#path-mtu) probes required by [RFC 8831 §5](../ref/os-transport/rfc8831.txt). A fixed small fragment limit and zero-window probes do not implement it.
- Audit active peer supervision and peer [SDP](glossary.md#sdp) message-size limits before claiming the full profile.
- Repeat independent browser transfers, reset/reuse and shutdown on the current runtime.

[Startup](sctp-capabilities.md), [weighted sending](rtc-sender.md) and [receive/reset](rtc-receive.md) have local checks. These do not prove every required behavior. Optional general-purpose [SCTP](glossary.md#sctp) extensions are separate from this WebRTC profile. [ICE work](rtc-work.md).
