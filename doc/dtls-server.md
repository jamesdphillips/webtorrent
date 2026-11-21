# DTLS server pipe

The OS pipe supports the [DTLS](glossary.md#dtls) server role. Use host `-`, a placeholder port, the usual callbacks/password, then an explicit local host/port. Port zero lets the OS choose. An explicit bind is required; raw UDP and TLS/TCP listener modes are rejected. This is internal pipe mode, not a CLI verb.

The first accepted connection is retained; later connections are canceled. The server requires the client's certificate and checks its supplied SHA-256 fingerprint. Identity import stays in memory. [Pipe framing](transport-io.md) and the opt-in [authenticated ready notice](transport-ready.md) remain unchanged.

`dash test/dtls-server.sh` checks IPv4/IPv6 binary exchange against installed OpenSSL, wrong pins, missing certificates and rejected modes. Tests require loopback bindings and hold OS-assigned ports. Both shells pass. [SDK records](../ref/SOURCES). Browser-offer/ICE integration still needs work.
