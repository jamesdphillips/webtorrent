# webtorrent

Read a local [torrent](../doc/glossary.md#torrent) without a download engine:

```sh
webtorrent info FILE.torrent | jq '.Files[].Path'
```

This prints JSON with the name, file lengths, path arrays, tracker fields, piece counts, and [info hash](../doc/glossary.md#info-hash). A single file has `[Name]` as its path; paths in a multi-file torrent are relative to its named root. No data files are fetched or written.

The reader supports v1 torrents, including hybrid files with v1 metadata. It rejects malformed input, invalid UTF-8 text, and lengths above 2^53−1 bytes without JSON output. OpenSSL hashes the original info bytes; no download engine or JavaScript runtime is needed.

Downloads and background seeding are pending. The small OS transport is a [prototype](../doc/glossary.md#prototype). [Progress](../doc/transport.md) · [Build](../doc/setup.md)
