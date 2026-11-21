# Remaining data-channel work

Local branch `prototype/rtc` preserves the private prototype, fixtures and evidence. Its tools expect `/tmp/webtorrent-ice-prototype`. Edit the shipped runtime under `lib/rtc`.

Complete [SCTP](glossary.md#sctp) message interleaving: couple fragment storage to acknowledgements and receive credit, add sender support and weighted channel scheduling, and coordinate reset, partial reliability and capability binding. Live I-DATA remains disabled.

Verify v2/dual-topic [WebRTC](glossary.md#webrtc) magnets. V1 metadata-to-pieces downloads pass in both shells. Finish TCP candidates for [ICE](glossary.md#ice). Trusted [TLS](glossary.md#tls) redirects and independent Safari, [NAT](glossary.md#nat) and [TURN](glossary.md#turn) checks remain open. External-traffic approvals are still pending.

The source/interface cap is 512 KiB. Current source uses 508986 bytes, leaving 15302 bytes. C uses 8168 bytes and must stay strictly below 8192. [Current runtime](rtc.md).
