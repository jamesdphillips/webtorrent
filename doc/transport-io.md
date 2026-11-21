# Transport pipe

Arguments: host, port, callbacks, password. See `test/dtls-handshake.sh`.

[UDP and local bind modes](udp.md).

[Clock](clock.md) · [Ready notice](transport-ready.md).

File descriptors:

- 0: datagrams to encrypt, each with a four-byte little-endian length then bytes; 1–4096 bytes per datagram.
- 1: decrypted datagrams with the same framing; a zero length signals a connection error.
- 3: [PKCS#12](glossary.md#pkcs12) client identity, smaller than 8192 bytes. Imported into process memory only.
- 4: expected peer SHA-256 fingerprint, exactly 32 raw bytes.

Close input only after expected replies arrive. The parent must supervise the child and close input on an error frame; a blocked input reader is not an independent network timeout. The initial handshake has a ten-second limit.

Trust comes from the supplied fingerprint. No keychain or trust settings change. This needs macOS 15+ on arm64; tested on 27.2.1. [Safari proof and limits](browser.md).
[TLS](tls.md) · [Plain TCP](plain-tcp.md).
