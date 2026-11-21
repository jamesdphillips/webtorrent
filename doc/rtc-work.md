# Remaining data-channel work

Edit shipped code under `lib/rtc`. Branch `prototype/rtc` preserves private work; its tools expect `/tmp/webtorrent-ice-prototype`.

Complete [SCTP](glossary.md#sctp) interleaving: couple fragment storage to acknowledgements and receive credit, add sender support and weighted scheduling, and coordinate reset, partial reliability and capability binding. Live I-DATA remains disabled.

V1 [WebRTC](glossary.md#webrtc) downloads pass both shells; v2/hybrid pass dash. Final shell checks remain open after concurrent failures. [Evidence](../ref/os-transport/rtc-magnet-tree-proof.json). Finish TCP candidates for [ICE](glossary.md#ice). Trusted [TLS](glossary.md#tls) redirects and independent Safari, [NAT](glossary.md#nat) and [TURN](glossary.md#turn) checks remain open. External-traffic approvals are pending.

Source uses 508986 of 524288 bytes; 15302 remain. Interfaces use 4389 bytes. C uses 8168 bytes and must stay below 8192. [Runtime](rtc.md).
