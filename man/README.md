# webtorrent

`webtorrent [download] SOURCE [--out DIR | --stdout]`

Accepts a local torrent file, HTTP(S) torrent URL, magnet URI, or 40-digit hex info hash. Quote URLs and magnets. The default output directory is `.`. Existing downloads are checked and resumed. All files are saved under their torrent names.

`--stdout` downloads to a private temp directory, checks the data, then writes the largest file's bytes. Equal sizes use the first file found. It needs disk space for the whole torrent. Temp files are removed on exit; logs go to stderr. A failed download emits no payload.

`webtorrent info FILE.torrent` lists local torrent metadata and files without a download.

Requires `aria2c`, a POSIX shell, and standard system tools. No WebRTC peers, media players, or background seeding. The process exits when the download ends.

[Engine options](https://aria2.github.io/manual/en/html/aria2c.html)
