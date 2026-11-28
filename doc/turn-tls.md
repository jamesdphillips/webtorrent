# Trusted TURN TLS redirects

Native [TURN](glossary.md#turn) [TLS](glossary.md#tls) uses OS trust. An authenticated redirect can change the reference name with ALTERNATE-DOMAIN, or retain it when absent. The connection still uses the returned numeric address. [RFC 8489](../ref/os-transport/rfc8489.txt).

[Checks](../test/turn-tls.sh) use loopback servers and a valid certificate for `*.localhost.direct`. Set absolute `TURN_TLS_ARCHIVE`, `TURN_TLS_CERT` and `TURN_TLS_CHAIN` paths, plus `TURN_TLS_PASSWORD` and `TURN_TLS_KEY_ENTRY`, then run `dash test/turn-tls.sh`. The key stays in its protected archive and enters the peer through a pipe. No trust changes. `DTLS_OPENSSL` selects an existing OpenSSL peer with `-cert_chain` support.

Both shells cover IPv4/IPv6, changed/retained names, payloads, allocation deletion and owner retirement. A wrong name fails before target requests. Without explicit inputs, the check skips. Certificate-status traffic may occur; independent server/NAT checks remain.
