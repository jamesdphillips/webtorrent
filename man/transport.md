# Outgoing peer transport

`webtorrent FILE.torrent --transport auto|tcp|utp` selects how outgoing connections carry metadata and pieces. It also applies to magnet metadata lookup.

`auto` is the default: try TCP first, with a two-second connection timeout. If no handshake bytes arrive, retry using [µTP](../doc/glossary.md#utp) over UDP. A partial or invalid handshake fails that peer without a transport retry. `tcp` and `utp` force one transport.

HTTP seeds and trackers retain their own transports. Incoming seed connections still use TCP; shared-port µTP seeding is pending. Independent µTP interoperability checks are also pending. No alternate engine is used.
