# Seed checked files

```sh
webtorrent seed FILE.torrent [--out DIR] [--port NUMBER]
```

Data defaults to this directory; the TCP/UDP port defaults to 6881. Put a multi-file [torrent](../doc/glossary.md#torrent)'s named root folder there, or a single torrent's named file.

File lengths and piece hashes are checked before listening or announcing. Missing, corrupt and linked files are rejected. The seed serves a private checked copy; later source edits do not change served bytes. Temporary space must hold one full payload.

The command runs until Ctrl-C, logging to stderr. It serves up to 16 TCP and 16 [µTP](../doc/glossary.md#utp) peers over IPv4/IPv6. The full [profile](profiles.md) adds four [WebRTC](../doc/glossary.md#webrtc) peers through ws/wss trackers. Upload counts include all transports. Shutdown closes peers and sends stopped announcements.

Allow TCP/UDP access to the port. [DHT](../doc/glossary.md#dht) and µTP share one UDP socket. Private torrents exclude DHT. [DHT settings](sources.md).
