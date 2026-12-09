# Engine scope

The CLI uses shell/awk for torrent and transport protocols, with small native helpers for OS calls. There is no alternate engine to select or install.

Downloads use HTTP seeds, trackers, [DHT](glossary.md#dht), TCP and [µTP](glossary.md#utp) peers. The full [profile](profiles.md) adds [WebRTC](glossary.md#webrtc) through ws/wss trackers. [Actual Safari transfers](browser.md) pass in both directions over local IPv4 and IPv6.

The [seed command](../man/seed.md) serves one checked snapshot through concurrent TCP, µTP and WebRTC workers. [Concurrency](concurrency.md) · [Browser seeding](browser-seed.md).

curl, nc, OpenSSL and OS libraries supply transport primitives. Native helpers build on demand with shcc and use a cache. Saved libtorrent and aria2 sources are historical research, not runtime dependencies. [Build](setup.md) · [Checks](checks.md).
