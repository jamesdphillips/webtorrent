# Engine setup

With Go 1.24+ and network access, run:

```sh
bin/install-engine
```

This builds Anacrolix v1.61.0 with C code and the piece database disabled. The engine goes to `${XDG_CACHE_HOME:-$HOME/.cache}/webtorrent-cli/bin/torrent`. No PATH change or Go install is needed to run it afterward.

Set `GO` to choose the build tool. `WEBTORRENT_ENGINE` can select an executable built with the same flags and command interface. The database-fallback warning on stderr is expected. See [engine choice](engines.md) and [usage](../man/README.md).
