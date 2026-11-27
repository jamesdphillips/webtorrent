# SCTP profile work

[WebRTC](glossary.md#webrtc) [baseline audit](../ref/os-transport/sctp-profile-audit.json): `88a042f`. Work remains:

- Reset works with an explicit opt-in. Enable it by default after native startup/shutdown and browser checks. [Reactor pair](rtc-reset-pair.md).
- Add [path MTU](glossary.md#path-mtu) probes required by [RFC 8831 §5](../ref/os-transport/rfc8831.txt). A fixed small fragment limit and zero-window probes do not implement it.
- Add [idle peer probes](../ref/os-transport/sctp-supervision-audit.json) and support for later [SDP](glossary.md#sdp) attribute changes. [Initial ports and limits](rtc-sdp.md) work.
- Repeat independent browser transfers, reset/reuse and shutdown on the current runtime.

[Startup](sctp-capabilities.md), [weighted sending](rtc-sender.md) and [receive/reset](rtc-receive.md) have local checks. These do not prove the full profile. Optional general-purpose [SCTP](glossary.md#sctp) extensions are separate from this WebRTC profile. [ICE work](rtc-work.md).
