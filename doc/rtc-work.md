# Remaining data-channel work

Edit shipped code under `lib/rtc`. Older prototypes live on `prototype/rtc`.

The runtime has tested [SCTP](glossary.md#sctp) [receipt/reset binding](rtc-receive.md), [queue emission](rtc-sender.md) and [pressure checks](sctp-irx-full.md). [Startup](sctp-capabilities.md) offers I-DATA by default with DATA fallback. [SCTP profile gaps](sctp-work.md) remain.

Native [WebRTC](glossary.md#webrtc) transfers have [reduced-tip checks](../ref/os-transport/reduced-native-proof.json). The [full suite](default-suite.md) passes on `88a042f`; Transmission is skipped. Earlier concurrent startup failures remain unexplained.

Finish TCP candidates for [ICE](glossary.md#ice). Trusted [TLS](glossary.md#tls) redirects and independent Safari, [NAT](glossary.md#nat) and [TURN](glossary.md#turn) checks remain. External-traffic approvals are pending.

Run the [quota check](../test/check-project-quotas.sh) for current source/interface use. C uses 8168 bytes and must stay below 8192. [Runtime](rtc.md).
