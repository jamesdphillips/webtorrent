# Library entry points

Set `LIB_DIR` to the absolute library root. Libraries never load CLI files.

```sh
LIB_DIR=$PWD/lib
. "$LIB_DIR/torrent/api.sh"
torrent_run info "$PWD/file.torrent" "$PWD" no "$PWD/.webtorrent-state" 6881 no ''
```

`torrent_run` takes MODE, SOURCE, OUT, STREAM, STATE, PORT, DHT, NODES, and optional RESUME (default no). MODE is info/download/seed; flags use yes/no. Paths are absolute. NODES holds bootstrap URLs, one per line. [Calls isolate state](library-lifetime.md). [Resume](../man/resume.md) requires download mode.

Other entry points: `native/build-datagram.sh` → `build_datagram OUTPUT`; `native/build-transport.sh` → `build_transport OUTPUT`; `ice/reply.sh` → `stun_reply USER PASS IP PORT`; `ice/route.sh` → `udp_route` with the [router arguments](udp-route.md).

Torrent helpers share private execution state inside `torrent_run`. Codecs remain callable through awk. `dash test/library.sh` tests a library-only copy, isolated calls, and native builds. [Budgets](modules.md).
