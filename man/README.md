# webtorrent

Read a local [torrent](../doc/glossary.md#torrent) or [HTTP/HTTPS torrent URL](sources.md):

```sh
webtorrent info FILE.torrent | jq '.Files[].Path'
```

JSON includes names, lengths, path arrays, tracker fields, and the [info hash](../doc/glossary.md#info-hash). Single-file paths are `[Name]`; multi-file paths are relative to the named root. The reader supports v1 metadata and rejects malformed text or lengths above 2^53−1 bytes.

`webtorrent FILE.torrent [--out DIR | --stdout]` uses HTTP seeds, then HTTP-tracker/TCP peers. Output defaults to the current directory. Every piece is checked before files appear; existing output is left alone. `--stdout` emits the largest file after verification. Temporary storage needs two copies of the payload. Shell/awk, curl, nc, and OpenSSL do the work.

Use [seed](seed.md) to serve checked files. Magnets, UDP trackers, DHT, browser peers, and v2-only torrents are pending. [Peer scope](../doc/peers.md) · [Build](../doc/setup.md)
