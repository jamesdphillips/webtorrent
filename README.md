Download and seed torrents with shell/awk and OS commands. Native helpers build on demand into your user cache, or come with [prebuilt profiles](man/profiles.md). [WebRTC](doc/rtc.md) has native transfer checks; see [browser validation](doc/sctp-work.md) for current limits.

Read a local torrent:

```sh
webtorrent info FILE.torrent | jq '.Files[].Path'
```

Download with `webtorrent FILE.torrent`, an HTTP/HTTPS torrent URL, or a magnet link. Every piece is checked before files appear. [Usage](man/README.md) · [Sources](man/sources.md)

Serve downloaded files with `webtorrent seed FILE.torrent`. [Seeding](man/seed.md)

[Progress](doc/transport.md) · [Setup](doc/setup.md) · [Checks](doc/checks.md) · [Contributing](doc/contrib.md)

[Library modules](doc/modules.md) · [Library usage](doc/library.md)
