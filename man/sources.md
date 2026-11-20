# Torrent sources

Pass a local file, HTTP/HTTPS URL, or v1/v2 [magnet](../doc/glossary.md#magnet) to `info`, `download`, or `seed`. Quote sources containing `&`:

```sh
webtorrent 'https://example.org/file.torrent' --out downloads
```

URL metadata has a 60-second and 16 MiB limit; redirects stay on HTTP/HTTPS. Magnets accept hex or base32 info hashes. Tracker and `x.pe` hints are tried first, then [DHT](../doc/glossary.md#dht). Metadata must match its info hash.

`--dht-node HOST:PORT` supplies a bootstrap instead of builtins; repeat it for more nodes. Bracket IPv6, for example `[::1]:6881`. Torrent `nodes` hints and saved routing contacts also work.

`--state DIR` selects the cache; default: `OUT/.webtorrent-state`. `--no-dht` disables DHT; `WEBTORRENT_DHT=no` disables it by default. Private torrents use tracker peers only.

UDP tracker URLs require a port; paths and queries are preserved. V2-only magnets remain pending.

[Usage](README.md) · [Seed files](seed.md)
