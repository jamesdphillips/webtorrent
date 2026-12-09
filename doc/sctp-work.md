# SCTP profile work

The [WebRTC](glossary.md#webrtc) [baseline audit](../ref/os-transport/sctp-profile-audit.json) records `88a042f`. [Startup](sctp-capabilities.md), [weighted sending](rtc-sender.md) and [receive/reset](rtc-receive.md) have native checks.

Reset is offered by default. [Safari evidence](../ref/os-transport/safari-current-reset-proof.json) covers IPv4/dash and IPv6/system-shell payloads, SID1 reset/reuse and shutdown. A delayed [unordered message](../ref/os-transport/safari-unordered-wire-proof.json) verifies real unordered DATA after the open acknowledgement. [Repeat](safari-current.md).

[SDP](glossary.md#sdp) [limits](rtc-sdp-update.md), [ports/zero](rtc-sdp-port.md), [DTLS identities](rtc-sdp-identity.md) and [rejected media](rtc-sdp-media.md) have native checks.

The [DTLS record ceiling](dtls-record-limit.md) bounds path probing. [CLI/browser checks](browser.md) pass locally; network and full-suite checks remain in [RTC work](rtc-work.md). General-purpose SCTP extensions stay separate.
