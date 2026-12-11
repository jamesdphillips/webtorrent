# SCTP profile work

The [WebRTC](glossary.md#webrtc) [baseline audit](../ref/os-transport/sctp-profile-audit.json) records `88a042f`. [Startup](sctp-capabilities.md), [weighted sending](rtc-sender.md) and [receive/reset](rtc-receive.md) have native checks.

Reset is offered by default. Historical [Safari evidence](../ref/os-transport/safari-current-reset-proof.json) covers payloads, SID1 reset/reuse and shutdown; delayed [unordered DATA](../ref/os-transport/safari-unordered-wire-proof.json) has a separate wire check. [Current CLI/browser transfers](browser.md) use the publication fix.

[SDP](glossary.md#sdp) [limits](rtc-sdp-update.md), [ports/zero](rtc-sdp-port.md), [DTLS identities](rtc-sdp-identity.md) and [rejected media](rtc-sdp-media.md) have native checks.

The [DTLS ceiling](dtls-record-limit.md) bounds probing. The [full suite](default-suite.md) passes locally; [field validation](rtc-work.md) remains. General SCTP extensions stay separate.
