Download torrents using shell/awk and OS commands. Native helpers build on demand into your user cache. A separate small WebRTC transport uses under 8 KiB of C compiled with `shcc`; its limited binary data channel works with Safari. Browser torrent transfers are pending.

Read a local torrent:

```sh
webtorrent info FILE.torrent | jq '.Files[].Path'
```

Download with `webtorrent FILE.torrent`, an HTTP/HTTPS torrent URL, or a magnet link. Every piece is checked before files appear. [Usage](man/README.md) · [Sources](man/sources.md)

Serve downloaded files with `webtorrent seed FILE.torrent`. [Seeding](man/seed.md)

[Progress](doc/transport.md) · [Setup](doc/setup.md) · [Checks](doc/checks.md) · [Contributing](doc/contrib.md)

[Library modules](doc/modules.md) · [Library usage](doc/library.md)
