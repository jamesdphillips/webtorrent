# Remaining data-channel work

Edit shipped code under `lib/rtc`. Older prototypes live on `prototype/rtc`.

Branch `interleave-receive` adds tested [SCTP](glossary.md#sctp) [receipt/reset binding](rtc-receive.md), [queue emission](rtc-sender.md) and [pressure checks](sctp-irx-full.md). Capability binding and broader admission/peer coverage remain. I-DATA is disabled.

V1/v2/hybrid [WebRTC](glossary.md#webrtc) downloads pass both shells on loopback. The full default suite passes on `03a65a7`; concurrent startup failures remain unexplained. [Proof](../ref/os-transport/dtls-startup-proof.json).

Finish TCP candidates for [ICE](glossary.md#ice). Trusted [TLS](glossary.md#tls) redirects and independent Safari, [NAT](glossary.md#nat) and [TURN](glossary.md#turn) checks remain. External-traffic approvals are pending.

Main source uses 509006 of 524288 bytes; 15282 remain. Interfaces use 4389 bytes. C uses 8168 bytes and must stay below 8192. [Runtime](rtc.md).
