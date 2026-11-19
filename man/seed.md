# Seed checked files

```sh
webtorrent seed FILE.torrent [--out DIR] [--port NUMBER]
```

Data defaults to the current directory; the TCP/UDP port defaults to 6881. For a multi-file [torrent](../doc/glossary.md#torrent), put its named root folder there. For a single file, put its named file there.

All file lengths and piece hashes are checked before listening or announcing. Missing, corrupt, and linked files are rejected. The seed serves a private checked copy, so later edits to the original files do not change served bytes. Temporary disk space must hold one full payload.

The command runs until Ctrl-C, logging to stderr. It handles up to 16 TCP and 16 [µTP](../doc/glossary.md#utp) peers over IPv4/IPv6. DHT and µTP share one UDP socket. Trackers use HTTP/HTTPS/UDP, with stopped announcements on normal shutdown. Upload counts include both peer transports. Private torrents exclude DHT. Allow TCP and UDP access to the port. Browser peers remain pending. [DHT settings](sources.md).
