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
dash test/sctp-tx.sh
dash test/sctp-retry.sh
dash test/sctp-rx.sh
dash test/browser-receive.sh
dash test/dcep.sh
dash test/stun.sh
dash test/stun-reply.sh
```

[DTLS](glossary.md#dtls) tests use macOS LibreSSL, mutual identity, binary datagrams, relays, and rejection cases. `DTLS_OPENSSL` selects a peer. `KEEP_WORK=yes` retains files. No installs. [Browser check](browser-check.md) · [Loss recovery](retry.md).

The rule check covers modes, syntax, links, hashes, and the C cap; it compiles `.c` only with shcc. Size checks bound files. [STUN checks](stun.md) use RFC vectors.

Legacy `test/swarm.sh` and `test/webtorrent.sh` need `WEBTORRENT_ENGINE`. They use aria2, BSD netcat, OpenSSL, and a public tracker. Neither proves this transport.
