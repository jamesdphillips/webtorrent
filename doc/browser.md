# Safari proof

On 2026-11-15, Safari 27.2 exchanged binary data with our [WebRTC](glossary.md#webrtc) prototype on macOS 27.2.1 arm64. It received `00 ff 0a 0d` and returned a fragmented 16 KiB byte pattern. Every byte passed reassembly checks. The channel stayed open with connected [ICE](glossary.md#ice)/DTLS and matched certificate fingerprints.

Safari opens a channel through [DCEP](glossary.md#dcep) on a fixed IPv4 path. [Dropped DATA recovery](retry.md) and [ordered receive](receive.md) pass. Full association/ACK timing, congestion control, heartbeats, stream reset, general ICE, and torrent logic remain pending.

No installs. Three native processes share one 38,784-byte binary; two shell routers use awk and OS commands. Authored C stays at 8,131 bytes; five direct OS imports. [Build and dependencies](udp.md) · [Repeat the probe](browser-check.md).
