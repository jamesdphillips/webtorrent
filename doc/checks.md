# Checks

Run from the repo root:

```sh
dash test/contrib.sh
dash test/check-project-quotas.sh
dash test/engine-default.sh
dash test/dtls-handshake.sh
dash test/sctp.sh
dash test/stun.sh
```

[DTLS](glossary.md#dtls) tests use macOS's LibreSSL peer, mutual authentication, binary datagrams, and rejection cases. `DTLS_OPENSSL` selects another existing test peer. No packages are installed. `KEEP_WORK=yes` retains test files. The awk codec uses independent RFC checksum vectors; [SCTP](glossary.md#sctp) association and browser tests remain pending.

The rule check covers source modes, shell syntax, links, source hashes, and the C cap; it compiles `.c` files only with shcc. Size checks bound files and totals. [STUN checks](stun.md) use RFC vectors, not live ICE.

Legacy `test/swarm.sh` and `test/webtorrent.sh` require `WEBTORRENT_ENGINE` explicitly. The first uses an existing aria2 seeder, BSD netcat, and OpenSSL; the second uses a public tracker. They are not proofs of the new transport.
