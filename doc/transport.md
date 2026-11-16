# Small transport

[DTLS](glossary.md#dtls) tests pass using public macOS APIs, `shcc`, and no installs:

```sh
dash test/dtls-handshake.sh
dash test/sctp.sh
```

The peer requires and validates our client certificate. The client checks the server fingerprint. Identity import uses process memory only. Wrong passwords, absent identity, and bad fingerprints fail. One authenticated session carries multiple binary datagrams both ways.

Runtime imports: Security, Network, CoreFoundation, libffi, and libSystem, all from the OS. The test peer is macOS's LibreSSL. Build tools: shcc, shell/awk, SDK, assembler, linker. Authored `.c` files total 8,174 bytes; the test prints binary size and rejects non-OS imports.

The awk [SCTP](glossary.md#sctp) codec passes published checksum vectors and malformed-packet checks; no association state exists yet.

Still needed: [ICE](glossary.md#ice), SCTP association/channel setup, browser tests, and torrent logic. [Pipe contract](transport-io.md). This is not yet a download engine.
