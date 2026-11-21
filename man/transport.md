# Outgoing peer transport

`webtorrent FILE.torrent --transport auto|tcp|utp` selects how outgoing connections carry metadata and pieces. It also applies to magnet metadata lookup.

`auto` is the default: try TCP first, with a two-second connection timeout. If no handshake bytes arrive, retry using [µTP](../doc/glossary.md#utp) over UDP. A partial or invalid handshake fails that peer without a transport retry. `tcp` and `utp` force one transport.

HTTP seeds and trackers retain their own transports. Seeds accept TCP and µTP on the same port number; DHT shares the UDP socket. The option controls outgoing peers. Plain transfers pass against Transmission; peers that require encrypted handshakes are unsupported. No alternate engine is used.

Peers found through ws/wss trackers use [WebRTC](../doc/glossary.md#webrtc) byte streams. The transport option selects native TCP/µTP peers. See [current scope](../doc/rtc.md).

Magnet metadata can also come through WebRTC trackers.
