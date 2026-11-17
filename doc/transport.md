# Small transport

[DTLS](glossary.md#dtls) tests pass using public macOS APIs, `shcc`, and no installs:

```sh
dash test/dtls-handshake.sh
dash test/dtls-relay.sh
```

The peer validates our client certificate; the client checks the server fingerprint. Identity import uses process memory only. Bad identities and fingerprints fail. Binary datagrams pass both ways, directly and through bound [UDP relay pipes](udp.md).

Imports: Security, Network, CoreFoundation, libffi, and libSystem, all from the OS. The test peer is macOS LibreSSL. Build: shcc, shell/awk, SDK, assembler, linker. Authored `.c`: 8,082 bytes plus 295 header bytes; tests reject non-OS imports.

The awk [SCTP](glossary.md#sctp) and [STUN](stun.md) codecs pass wire checks. A [limited Safari binary channel](browser.md) passes cookie setup, channel OPEN/ACK, DATA, and cumulative ACKs.

Still needed: general [ICE](glossary.md#ice), SCTP reliability, and peer downloads. [HTTP seed downloads](../man/README.md) work. [Pipe contract](transport-io.md).
