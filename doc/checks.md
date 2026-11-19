# Checks

Run from the repo root:

```sh
dash test/all.sh
```

The suite checks shell rules, source hashes, quotas, torrent transfers, and transport codecs. Each check can run alone with dash.

[DTLS](glossary.md#dtls) tests use macOS LibreSSL, mutual identity, binary datagrams, relays, and rejection cases. `DTLS_OPENSSL` selects a peer. `KEEP_WORK=yes` retains transport test files. No installs. [Browser check](browser-check.md) · [Loss recovery](retry.md).

C compiles only with shcc and must remain below 8 KiB. Size checks bound authored files. [STUN checks](stun.md) use RFC vectors.

[Peer scope and rejection checks](peers.md) · [Torrent URL checks](../test/torrent-url.sh)

[Independent magnet check](../test/magnet-interop.sh) uses installed aria2. [µTP check](utp-interop.md) uses installed Transmission. No installs.

[UDP tracker checks](trackers.md) include packet loss, source validation, IPv6, and shutdown.

[DHT engine checks](dht.md) cover packets, routing, lookup, and local IPv4/IPv6 sockets.
