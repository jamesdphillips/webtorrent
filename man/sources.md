# Torrent sources

Pass a local file or HTTP/HTTPS URL to `info`, `download`, or `seed`. Quote URLs containing `&` or other shell characters:

```sh
webtorrent 'https://example.org/file.torrent' --out downloads
```

URL metadata is fetched privately, then checked by the same reader as local files. Redirects may use only HTTP/HTTPS. The metadata fetch has a 60-second limit and a 16 MiB size limit. Invalid metadata produces no JSON or downloaded payload; temporary files are removed.

[Usage](README.md) · [Seed local data](seed.md)
