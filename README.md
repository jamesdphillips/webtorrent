Build a small WebRTC transport from OS facilities, shell/awk, and under 8 KiB of C compiled with `shcc`. A limited binary data channel works with Safari. This is a prototype; the torrent engine is pending.

```sh
bin/build-transport /tmp/webtorrent-dtls
```

Read a local torrent without an engine:

```sh
bin/webtorrent info FILE.torrent | jq '.Files[].Path'
```

Download a local torrent through its HTTP seeds with `bin/webtorrent FILE.torrent`. Every piece is checked before files appear. Peer downloads are pending. [Usage](man/README.md)

[Progress](doc/transport.md) · [Setup](doc/setup.md) · [Checks](doc/checks.md) · [Contributing](doc/contrib.md)
