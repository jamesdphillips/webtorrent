# Torrent metadata

`webtorrent info SOURCE` reads local files, HTTP/HTTPS torrent URLs, and v1/v2 magnets.

V1 and hybrid torrents retain their 40-digit SHA-1 `InfoHash`. V2-only torrents have a 64-digit SHA-256 `InfoHash`; their piece layers must match the roots committed by the info dictionary.

`Files[].Path` holds path components. V2 paths come from the file tree; `Name` is advisory. `TotalLength` sums declared files. `NumPieces` counts file-aligned pieces and excludes empty files; alignment gaps add no files to JSON.

Text must be valid UTF-8 and lengths must fit the exact range 0 through 2^53−1. Unsupported metadata versions and malformed layers are rejected.

V2-only downloads, seeding and hexadecimal `btmh` magnets work over TCP and µTP. [Contributor checks](../doc/v2.md).
