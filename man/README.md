# webtorrent

The small transport is a [prototype](../doc/glossary.md#prototype); it cannot download torrents yet. No engine is selected or installed automatically. [Progress](../doc/transport.md) · [Build](../doc/setup.md)

The legacy shell interface remains available only with an explicit `WEBTORRENT_ENGINE` executable:

`webtorrent [download] SOURCE [--out DIR | --stdout]`

Pass a local [torrent](../doc/glossary.md#torrent), torrent URL, [magnet](../doc/glossary.md#magnet), or 40-digit hex [info hash](../doc/glossary.md#info-hash). Quote URLs and magnets. Output defaults to `.`; names come from the torrent. Oversized existing files are not trimmed by the prior engine.

`--stdout` saves the whole torrent privately, then emits its largest file; ties use the first found. Temp files are cleared on exit. Logs use stderr; failed downloads emit no payload.

`webtorrent info FILE.torrent` lists local file details through the selected legacy engine. Background seeding is deferred.
