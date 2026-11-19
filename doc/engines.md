# Engine scope

The route is a small [DTLS](glossary.md#dtls) pipe using OS libraries, with protocol logic in shell/awk. A limited [WebRTC](glossary.md#webrtc) binary channel works with Safari; browser torrent transfers are pending. See [progress](transport.md).

The Go adapter is removed. The downloader uses shell/awk, curl, nc, and OpenSSL for HTTP seeds, HTTP/UDP trackers, and [DHT](dht.md). TCP peers provide checked pieces. The UDP/TCP helper uses OS sockets via shcc. [Peer scope](peers.md).

The [seed command](../man/seed.md) checks local data and serves one snapshot through a shared native listener and 16 shell peer workers. [Concurrency](concurrency.md).

No alternate engine is selected or installed. The saved libtorrent and aria2 sources are past research, not runtime dependencies. [Build](setup.md) · [Checks](checks.md)
