# Rejected media

A zero port on the [SDP](glossary.md#sdp) media line removes the stream and closes its [SCTP](glossary.md#sctp), [DTLS](glossary.md#dtls) and carrier owners. This differs from [SCTP port zero](rtc-sdp-port.md), which retains DTLS. See [RFC 8841 §10](../ref/os-transport/rfc8841.txt) and [RFC 3264 §8.2](../ref/os-transport/rfc3264.txt).

Initial and later rejected offers receive zero-port answers. Rejected descriptions may omit media attributes. The private `SERIAL remove` request publishes a zero-port offer and freezes media until its answer; a positive answer fails. The existing 50-second answer deadline closes unanswered removals. Removal ends this worker; a new stream needs a new owner. `media-closed` marks completed cleanup, not graceful SCTP shutdown.

[Native checks](../test/rtc-sdp-media.sh) cover initial rejection, live UDP/TCP, IPv6, pending offers, stream wrappers and owner retirement. [Open work](sctp-work.md).
