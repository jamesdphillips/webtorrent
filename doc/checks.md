# Checks

After [setup](setup.md), run from the repo root:

```sh
dash test/contrib.sh
dash test/check-project-quotas.sh
dash test/swarm.sh
dash test/webtorrent.sh
```

The local test uses aria2, BSD netcat, and OpenSSL. It checks URLs, magnets, info, stdout, multi-file output, corrupt-file recovery, errors, and cleanup through dash.

The [WebRTC](glossary.md#webrtc) test uses two native peers and a public WebSocket tracker. Both disable TCP, uTP, DHT, and webseeds. It checks stdout bytes and magnet metadata with `--out`. `WEBTORRENT_TRACKER` selects a tracker; network failure can fail this test.

Commands have a 30-second limit. `KEEP_WORK=yes` retains test files. Other checks cover modes, syntax, doc links, source hashes, and sizes; they cannot prove every design or writing rule.
