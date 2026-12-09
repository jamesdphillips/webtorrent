# Current Safari checks

Safari 27.2 and the actual CLI pass local [WebRTC](glossary.md#webrtc) torrent transfers in both directions: IPv4/dash and IPv6/system shell. Cases use local trackers, exchange 20129 metadata bytes and verify 40000 payload bytes.

[Safari to CLI](../ref/os-transport/safari-cli-await-proof.json) covers magnet discovery and download. [CLI to Safari](../ref/os-transport/safari-cli-seed-proof.json) covers checked seed data, browser hash checks, upload counts, stopped announcements and Close 1000. Native channel reset, association shutdown and actor retirement pass.

[Peer learning](ice-udp-await.md), [reset/reuse](safari-current.md) and [unordered DATA](sctp-work.md) have separate checks.

Public services were off. Background Safari reliability, [NAT](glossary.md#nat)/[TURN](glossary.md#turn) traversal and a fresh full suite remain unproved. [Work left](rtc-work.md) · [Early probe](browser-check.md).
