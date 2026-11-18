# Torrent sources

Pass a local file, HTTP/HTTPS URL, or v1 [magnet](../doc/glossary.md#magnet) to `info`, `download`, or `seed`. Quote sources containing `&` or other shell characters:

```sh
webtorrent 'https://example.org/file.torrent' --out downloads
```

URL metadata is fetched privately, then checked by the same reader as local files. Redirects may use only HTTP/HTTPS. The metadata fetch has a 60-second limit and a 16 MiB size limit. Invalid metadata produces no JSON or downloaded payload; temporary files are removed.

Magnets accept 40-digit hex or 32-character base32 info hashes. Metadata is obtained from `tr` HTTP/HTTPS trackers or `x.pe` peer hints, then checked against the [info hash](../doc/glossary.md#info-hash). DHT discovery and v2-only magnets are pending. Seeders also serve checked metadata to magnet clients.

[Usage](README.md) · [Seed local data](seed.md)
