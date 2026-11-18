# Checks

Run from the repo root:

```sh
dash test/all.sh
```

The suite covers modes, syntax, links, source hashes, quotas, local and URL metadata, HTTP seeds, TCP peers, seeding, and transport codecs. Each check in `test/all.sh` can also run alone with dash.

[DTLS](glossary.md#dtls) tests use macOS LibreSSL, mutual identity, binary datagrams, relays, and rejection cases. `DTLS_OPENSSL` selects a peer. `KEEP_WORK=yes` retains transport test files. No installs. [Browser check](browser-check.md) · [Loss recovery](retry.md).

C compiles only with shcc and must remain below 8 KiB. Size checks bound authored files. [STUN checks](stun.md) use RFC vectors.

[Peer scope and rejection checks](peers.md) · [Torrent URL checks](../test/torrent-url.sh)

[Optional independent magnet check](../test/magnet-interop.sh) uses an already-installed aria2 peer; it installs nothing.

[UDP tracker checks](trackers.md) include packet loss, source validation, IPv6, and shutdown.
