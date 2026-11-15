# webtorrent

Install [aria2](../doc/glossary.md#aria2), e.g. `brew install aria2`.

`webtorrent [download] SOURCE [--out DIR | --stdout]`

Pass a local [torrent](../doc/glossary.md#torrent), torrent URL, [magnet](../doc/glossary.md#magnet), or 40-digit hex [info hash](../doc/glossary.md#info-hash). Quote URLs and magnets. The default directory is `.`. All files keep their torrent names; existing data is checked and resumed.

`--stdout` saves the whole download in a private temp directory, then emits the largest file's bytes. Ties use the first file found. It clears temp files on exit. Logs go to [stderr](../doc/glossary.md#streams). Failed downloads emit no payload.

`webtorrent info FILE.torrent` lists local file details without downloading.

No [WebRTC](../doc/glossary.md#webrtc), players, or background [seeding](../doc/glossary.md#seeding). Exit follows download completion. See the [engine manual](../ref/aria2/aria2c.rst).
