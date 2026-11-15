Download torrents with POSIX shell and [aria2](https://aria2.github.io/). No JavaScript runtime or build step.

```sh
brew install aria2
bin/webtorrent download file.torrent --out downloads
bin/webtorrent 'magnet:?xt=urn:btih:…' --stdout > file
bin/webtorrent info file.torrent
```

[Usage](man/README.md) · [Contributing](doc/README.md)
