# Small transport

[DTLS](glossary.md#dtls) tests pass using macOS APIs, `shcc`, and no installs:

```sh
dash test/dtls-handshake.sh
dash test/dtls-relay.sh
```

Peers validate client certificates; the client checks the server fingerprint. Identity import uses process memory only. Bad identities and fingerprints fail. Binary datagrams pass both ways, directly and through [UDP relay pipes](udp.md).

DTLS imports: OS Security, Network, CoreFoundation, and libSystem. The test peer is macOS LibreSSL. Build: shcc, shell/awk, SDK, assembler, linker. [Source and binary costs](dependencies.md). [Raw UDP](datagram.md) imports only libSystem.

The awk [SCTP](glossary.md#sctp) and [STUN](stun.md) codecs pass wire checks. A [limited Safari binary channel](browser.md) passes cookie setup, channel OPEN/ACK, DATA, and cumulative ACKs.

See the [torrent data-channel runtime](rtc.md) for CLI streams and remaining ICE/SCTP work. Independent browser interoperability is pending. [Pipe contract](transport-io.md).
