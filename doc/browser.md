# Safari proof

On 2026-11-15, Safari 27.2 exchanged binary messages with our [WebRTC](glossary.md#webrtc) prototype on macOS 27.2.1 arm64. The browser received `00 ff 0a 0d`; our pipe received `ff 00 0d 0a`. Safari reported an open channel with four bytes sent and received, connected [ICE](glossary.md#ice)/DTLS, and ECDHE-ECDSA-AES128-GCM. Certificate fingerprints matched both ways. The native side checked [SCTP](glossary.md#sctp) checksums/tags and sent a cumulative ACK.

Safari opens a channel through [DCEP](glossary.md#dcep) on a fixed IPv4 path. [Dropped DATA recovery](retry.md) also passes. This proves a small exchange. Full SCTP timers, fragmentation, receive ordering, congestion control, heartbeats, general ICE, and torrent logic remain pending.

No installs. Three native processes share one 38,784-byte binary; two shell routers use awk and OS commands. Authored C stays at 8,131 bytes; five direct OS imports. [Build and dependencies](udp.md) · [Repeat the probe](browser-check.md).
