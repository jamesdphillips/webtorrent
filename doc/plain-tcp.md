# Plain TCP pipe

Use `tcp` as the third transport argument for a plain [TCP](glossary.md#tcp) connection. The remaining callback arguments match [TLS mode](tls.md); identity and fingerprint inputs are unused. Only `tls` selects OS certificate trust.

Input and output use the [pipe framing](transport-io.md). TCP preserves bytes, not record boundaries: callers must join received chunks. The optional local host/port and `+` ready notice work in both stream modes. Plain mode reports connection readiness without authenticating the peer.

`dash test/tcp.sh` checks IPv4 and IPv6, ordinary and bound endpoints, readiness before writes, and exact binary bytes in both directions against an independent local `nc` listener. It needs no trust changes or public server.
