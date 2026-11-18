# Seed checked files

```sh
webtorrent seed FILE.torrent [--out DIR] [--port NUMBER]
```

The default data directory is the current directory; the default TCP port is 6881. For a multi-file [torrent](../doc/glossary.md#torrent), the named root folder must be inside the data directory. For a single file, its name must be there.

All file lengths and piece hashes are checked before listening or announcing. Missing, corrupt, and linked files are rejected. The seed serves a private checked copy, so later edits to the original files do not change served bytes. Temporary disk space must hold one full payload.

The command runs in the foreground until Ctrl-C. Logs go to stderr. It handles one incoming TCP peer at a time over IPv4/IPv6 and announces to HTTP/HTTPS/UDP trackers, including a stopped event on shutdown. Incoming peers need TCP access to the selected port. Browser peers and DHT are not supported.
