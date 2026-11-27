# WebRTC seeding

The CLI advertises through ws/wss trackers and connects [WebRTC](glossary.md#webrtc) offers to seed workers sharing its verified file snapshot and identity.

Run `dash test/rtc-seed.sh`. In each CLI/channel shell profile, one real CLI seed serves two simultaneous CLI downloaders. Every client verifies 40000 binary bytes; the fixture requires overlapping live workers and exactly 80000 uploaded bytes. [Concurrent evidence](../ref/os-transport/rtc-seed-concurrent-proof.json).

Worker data includes the native clock for [PEX](glossary.md#pex) polling. [Clock regression](../ref/os-transport/rtc-seed-clock-proof.json).

The older [Safari proof](../ref/os-transport/safari-native-seed-proof.json) checks IPv4/IPv6 worker transfers but bypasses CLI discovery and snapshot setup. Current independent browser validation remains open.

[Opposite direction](browser-torrent.md) · [Remaining work](rtc-work.md) · [Run records](../ref/UPSTREAM).
