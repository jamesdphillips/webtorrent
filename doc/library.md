# Library entry points

Set `LIB_DIR` to the absolute library root. Libraries do not load CLI files.

```sh
LIB_DIR=$PWD/lib
. "$LIB_DIR/torrent/api.sh"
torrent_run info "$PWD/file.torrent" "$PWD" no "$PWD/.webtorrent-state" 6881 no ''
```

`torrent_run` takes MODE, SOURCE, OUT, STREAM, STATE, PORT, DHT, NODES, then optional RESUME (no) and TRANSPORT (auto). MODE is info/download/seed; flags use yes/no. Paths are absolute. NODES holds bootstrap URLs, one per line. [Calls isolate state](library-lifetime.md). [Resume](../man/resume.md) · [Transport](../man/transport.md).

Other entry points: `native/build-datagram.sh` → `build_datagram OUTPUT`; `native/build-transport.sh` → `build_transport OUTPUT`; `ice/reply.sh` → `stun_reply USER PASS IP PORT`; `ice/route.sh` → `udp_route` with the [router arguments](udp-route.md).

Helpers share state; call codecs with awk. [µTP streams](utp-stream.md) · [Merkle roots](v2.md). `dash test/library.sh` checks isolated calls and native builds. [Budgets](modules.md).
