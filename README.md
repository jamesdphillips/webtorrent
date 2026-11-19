Download v1 torrents using shell/awk and OS commands. A separate small WebRTC transport uses under 8 KiB of C compiled with `shcc`; its limited binary data channel works with Safari. Browser torrent transfers are pending.

```sh
bin/webtorrent-build-transport /tmp/webtorrent-dtls
```

Read a local torrent without an engine:

```sh
bin/webtorrent info FILE.torrent | jq '.Files[].Path'
```

Download with `bin/webtorrent FILE.torrent`, an HTTP/HTTPS torrent URL, or a v1 magnet link. HTTP seeds and TCP peers from HTTP/UDP trackers are supported. Every piece is checked before files appear. [Usage](man/README.md) · [Sources](man/sources.md)

Serve downloaded files with `bin/webtorrent seed FILE.torrent`. [Seeding](man/seed.md)

[Progress](doc/transport.md) · [Setup](doc/setup.md) · [Checks](doc/checks.md) · [Contributing](doc/contrib.md)

[Library modules](doc/modules.md) · [Library usage](doc/library.md)
