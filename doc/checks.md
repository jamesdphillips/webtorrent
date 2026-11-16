# Checks

Run from the repo root:

```sh
dash test/contrib.sh
dash test/check-project-quotas.sh
dash test/engine-default.sh
dash test/clock.sh
dash test/dtls-handshake.sh
dash test/udp.sh
dash test/udp-route.sh
dash test/dtls-relay.sh
dash test/sctp.sh
dash test/sctp-session.sh
dash test/dcep.sh
dash test/stun.sh
dash test/stun-reply.sh
```

[DTLS](glossary.md#dtls) tests use macOS LibreSSL, mutual authentication, binary datagrams, UDP relays, and rejection cases. `DTLS_OPENSSL` selects another existing peer. No installs. `KEEP_WORK=yes` retains DTLS test files. Codecs use RFC vectors and a captured Safari cookie. [Manual browser proof](browser-check.md).

The rule check covers modes, syntax, links, source hashes, and the C cap; it compiles `.c` files only with shcc. Size checks bound files. [STUN checks](stun.md) use RFC vectors.

Legacy `test/swarm.sh` and `test/webtorrent.sh` need explicit `WEBTORRENT_ENGINE`. They use aria2, BSD netcat, OpenSSL, and a public tracker. Neither proves the new transport.
