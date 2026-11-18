# Library entry points

Set `LIB_DIR` to the absolute library root. Libraries never load CLI files.

```sh
LIB_DIR=$PWD/lib
. "$LIB_DIR/torrent/api.sh"
torrent_run info "$PWD/file.torrent" "$PWD" no "$PWD/.webtorrent-state" 6881 no ''
```

`torrent_run` takes MODE, SOURCE, OUT, STREAM, STATE, PORT, DHT, NODES. MODE is info/download/seed; STREAM and DHT use yes/no. SOURCE is an absolute file path or URI; OUT and STATE are absolute paths. NODES holds newline-separated bootstrap URLs. [Calls isolate work, traps, and locale](library-lifetime.md).

Other entry points: `native/build-datagram.sh` → `build_datagram OUTPUT`; `native/build-transport.sh` → `build_transport OUTPUT`; `ice/reply.sh` → `stun_reply USER PASS IP PORT`; `ice/route.sh` → `udp_route` with the [router arguments](udp-route.md).

Torrent helpers share private execution state inside `torrent_run`. Codecs remain callable through awk. `dash test/library.sh` tests a library-only copy, isolated calls, and native builds. [Budgets](modules.md).
