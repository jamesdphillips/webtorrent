# webtorrent

Read a local [torrent](../doc/glossary.md#torrent) or [HTTP/HTTPS torrent URL](sources.md):

```sh
webtorrent info FILE.torrent | jq '.Files[].Path'
```

JSON includes names, lengths, path arrays, tracker fields, and the [info hash](../doc/glossary.md#info-hash). Read the [metadata formats and limits](info.md).

`webtorrent FILE.torrent [--out DIR | --stdout]` uses HTTP seeds, then HTTP/UDP trackers and [TCP/µTP peers](transport.md). Output defaults to the current directory. Every piece is checked before files appear; existing output is left alone. `--stdout` emits the largest file after verification. Temporary storage needs two copies of the payload. Shell/awk, curl, nc, and OpenSSL do the work.

Use [seed](seed.md) to serve files. [Prebuilt profiles](profiles.md) select optional modules; full includes WebRTC. [Peers](../doc/peers.md) · [PEX](pex.md) · [Resume](resume.md) · [Requirements](../doc/setup.md)
