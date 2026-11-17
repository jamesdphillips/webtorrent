# Checks

Run from the repo root:

```sh
dash test/contrib.sh
dash test/check-project-quotas.sh
dash test/quota-categories.sh
dash test/engine-default.sh
dash test/torrent-info.sh
dash test/download.sh
dash test/tracker-response.sh
dash test/peer-download.sh
dash test/seed.sh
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

Rules check modes, syntax, links, hashes, and the C cap; `.c` uses shcc. [STUN checks](stun.md) use RFC vectors.

[Peer scope and rejection checks](peers.md).
