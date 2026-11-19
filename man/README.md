# webtorrent

Read a local [torrent](../doc/glossary.md#torrent) or [HTTP/HTTPS torrent URL](sources.md):

```sh
webtorrent info FILE.torrent | jq '.Files[].Path'
```

JSON includes names, lengths, path arrays, tracker fields, and the [info hash](../doc/glossary.md#info-hash). Single-file paths are `[Name]`; multi-file paths are relative to the named root. The reader supports v1 metadata and rejects malformed text or lengths above 2^53−1 bytes.

`webtorrent FILE.torrent [--out DIR | --stdout]` uses HTTP seeds, then HTTP/UDP trackers and [TCP/µTP peers](transport.md). Output defaults to the current directory. Every piece is checked before files appear; existing output is left alone. `--stdout` emits the largest file after verification. Temporary storage needs two copies of the payload. Shell/awk, curl, nc, and OpenSSL do the work.

Use [seed](seed.md) to serve files. Browser peers and v2-only torrents are pending. [Peers](../doc/peers.md) · [PEX](pex.md) · [Resume](resume.md) · [Build](../doc/setup.md)
