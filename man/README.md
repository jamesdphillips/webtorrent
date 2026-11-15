# webtorrent

Build the native [engine](../doc/engines.md) once with `bin/install-engine`; [setup](../doc/setup.md) needs Go 1.24+.

`webtorrent [download] SOURCE [--out DIR | --stdout]`

Pass a local [torrent](../doc/glossary.md#torrent), torrent URL, [magnet](../doc/glossary.md#magnet), or 40-digit hex [info hash](../doc/glossary.md#info-hash). Quote URLs and magnets. Output defaults to `.`; names come from the torrent. Existing data is checked and reused; oversized existing files are not trimmed.

`--stdout` downloads to a private temp directory, then emits the largest file. Ties use the first file found. It clears temp files on exit. Logs go to [stderr](../doc/glossary.md#streams); failed downloads emit no payload.

`webtorrent info FILE.torrent` lists local file details.

[WebRTC](../doc/glossary.md#webrtc) peers need a `ws://` or `wss://` tracker in the source. Normal torrent peers also work. The process exits when done; background seeding is deferred.
