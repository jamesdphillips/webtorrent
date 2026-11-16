# Small transport

[DTLS](glossary.md#dtls) tests pass using public macOS APIs, `shcc`, and no new installs:

```sh
dash test/dtls-handshake.sh
```

The client checks the server certificate's SHA-256 fingerprint, receives encrypted payload, and rejects wrong or malformed fingerprints. This is a DTLS client probe, not yet WebRTC.

Runtime imports: Security, Network, CoreFoundation, system libffi, and libSystem. All ship with macOS. No Go, libtorrent, Boost, or external TLS library is linked into this probe. Build tools are shcc, shell/awk, SDK, assembler, and linker. Existing OpenSSL is a test peer only.

All authored C totals 7,565 bytes. The test prints binary size and direct library imports; it rejects non-OS libraries. Only macOS arm64 is tested.

Still needed: client identity, [ICE](glossary.md#ice) packet routing, [SCTP](glossary.md#sctp), data-channel setup, and browser tests. Torrent logic stays in shell/awk. The old CLI is not yet replaced.
