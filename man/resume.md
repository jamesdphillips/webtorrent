# Resume TCP downloads

Keep checked [torrent](../doc/glossary.md#torrent) pieces across runs:

```sh
webtorrent FILE.torrent --resume --state saved-pieces --out downloads
```

Repeat the command after a failed transfer. Only complete, hash-checked TCP pieces are saved. Partial pieces are fetched again. Every saved piece is rechecked before reuse; a complete cache can supply the payload without tracker or peer contact. Magnets still need metadata resolution first.

`--state DIR` selects the cache; the default is `OUT/.webtorrent-state`. Existing output remains protected. Saved pieces remain after success and can take another payload's worth of disk space. Remove the state directory when its saved pieces and DHT routes are no longer needed.

This flag applies to downloads. HTTP seed transfers still fetch full files; HTTP partial-transfer resume is pending. [Source options](sources.md) · [Checks](../doc/resume.md).
