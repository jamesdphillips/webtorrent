# webtorrent

Read a local [torrent](../doc/glossary.md#torrent) without a download engine:

```sh
webtorrent info FILE.torrent | jq '.Files[].Path'
```

JSON includes names, lengths, path arrays, tracker fields, and the [info hash](../doc/glossary.md#info-hash). Single-file paths are `[Name]`; multi-file paths are relative to the named root. The reader supports v1 metadata and rejects malformed text or lengths above 2^53−1 bytes.

`webtorrent FILE.torrent [--out DIR | --stdout]` downloads from listed HTTP/HTTPS seeds. Output defaults to the current directory. Every piece is checked before files appear; existing output is left alone. `--stdout` emits the largest file after verification. Temporary storage needs two copies of the payload. Shell/awk, curl, and OpenSSL do the work.

Peer downloads and seeding are pending. [Progress](../doc/transport.md) · [Build](../doc/setup.md)
