# Small transport

[DTLS](glossary.md#dtls) tests pass using macOS APIs, `shcc`, and no installs:

```sh
dash test/dtls-handshake.sh
dash test/dtls-relay.sh
```

Peers validate client certificates; the client checks the server fingerprint. Identity import uses process memory only. Bad identities and fingerprints fail. Binary datagrams pass both ways, directly and through [UDP relay pipes](udp.md).

DTLS imports: OS Security, Network, CoreFoundation, and libSystem. The test peer is macOS LibreSSL. Build: shcc, shell/awk, SDK, assembler, linker. All authored `.c`: 8,166 bytes plus 3,445 header bytes. [Raw UDP](datagram.md) imports only libSystem.

The awk [SCTP](glossary.md#sctp) and [STUN](stun.md) codecs pass wire checks. A [limited Safari binary channel](browser.md) passes cookie setup, channel OPEN/ACK, DATA, and cumulative ACKs.

Full [ICE](glossary.md#ice), SCTP reliability, and browser torrent transfers remain pending. [CLI downloads](../man/README.md) work separately. [Pipe contract](transport-io.md).
