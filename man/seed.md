# Seed checked files

```sh
webtorrent seed FILE.torrent [--out DIR] [--port NUMBER]
```

The default data directory is the current directory; the default TCP port is 6881. For a multi-file [torrent](../doc/glossary.md#torrent), the named root folder must be inside the data directory. For a single file, its name must be there.

All file lengths and piece hashes are checked before listening or announcing. Missing, corrupt, and linked files are rejected. The seed serves a private checked copy, so later edits to the original files do not change served bytes. Temporary disk space must hold one full payload.

The command runs until Ctrl-C, logging to stderr. It handles up to 16 TCP peers at once over IPv4/IPv6 and announces to HTTP/HTTPS/UDP trackers, including stopped on normal shutdown. DHT announces verified, listening seeds; private torrents exclude DHT. Incoming peers need TCP access to the port. Browser peers remain pending. [DHT settings](sources.md).
