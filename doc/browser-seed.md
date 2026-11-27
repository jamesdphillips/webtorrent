# WebRTC seeding

The CLI advertises through ws/wss trackers and connects [WebRTC](glossary.md#webrtc) offers to seed workers sharing its verified file snapshot and identity. Worker data includes the existing native clock for [PEX](glossary.md#pex) polling.

Run `dash test/rtc-seed.sh`. Both CLI/channel shell profiles serve 40000 binary bytes through an owned loopback tracker to a real CLI downloader, which verifies the pieces. [Clock regression and CLI evidence](../ref/os-transport/rtc-seed-clock-proof.json) records the missing-helper failure and fix. Concurrent WebRTC seed-manager coverage remains open.

The older [Safari proof](../ref/os-transport/safari-native-seed-proof.json) verifies native worker transfers over IPv4/IPv6 but bypasses CLI discovery and snapshot setup. It does not establish current independent browser behavior.

[Opposite direction](browser-torrent.md) · [Remaining work](rtc-work.md) · [Run records](../ref/UPSTREAM).
