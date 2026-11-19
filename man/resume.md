# Resume downloads

Keep checked [torrent](../doc/glossary.md#torrent) pieces across runs:

```sh
webtorrent FILE.torrent --resume --state saved-pieces --out downloads
```

Repeat after a failed transfer. Complete TCP pieces are saved and rechecked before reuse. Partial TCP pieces are fetched again. HTTP seeds retain partial files and request the remaining bytes; servers that ignore ranges fall back to a full fetch. Cached HTTP bytes remain provisional until all torrent piece hashes match. Changed or corrupt prefixes are discarded and fetched again.

`--state DIR` selects the cache; default: `OUT/.webtorrent-state`. Existing output stays protected. Saved data remains after success and uses extra disk space. Remove the state directory when its data and DHT routes are no longer needed.

Complete caches work without peers or HTTP servers. Magnets still need metadata resolution. This flag applies to downloads. [Sources](sources.md) · [Checks](../doc/resume.md).
