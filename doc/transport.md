# Small transport

[DTLS](glossary.md#dtls) tests pass using public macOS APIs, `shcc`, and no installs:

```sh
dash test/dtls-handshake.sh
dash test/dtls-relay.sh
```

The peer validates our client certificate; the client checks the server fingerprint. Identity import uses process memory only. Bad identities and fingerprints fail. Binary datagrams pass both ways, directly and through bound [UDP relay pipes](udp.md).

Runtime imports: Security, Network, CoreFoundation, libffi, and libSystem, all from the OS. The test peer is macOS LibreSSL. Build: shcc, shell/awk, SDK, assembler, linker. Authored `.c` files: 8,186 bytes; the test prints size and rejects non-OS imports.

The awk [SCTP](glossary.md#sctp) and [STUN](stun.md) codecs pass wire checks. A [limited Safari binary channel](browser.md) now passes cookie setup, DATA, and cumulative ACKs.

Still needed: general [ICE](glossary.md#ice), SCTP reliability, channel negotiation, and torrent logic. [Pipe contract](transport-io.md). This cannot download yet.
