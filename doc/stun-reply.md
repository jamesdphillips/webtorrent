# STUN reply

Internal prototype: `bin/webtorrent-stun-reply USERNAME PASSWORD PEER_IPV4 PEER_PORT` reads one [STUN](glossary.md#stun) packet from stdin, up to 4096 bytes. It emits a 64-byte Binding success response only after the expected username, keyed digest, and fingerprint pass. Failure emits no response.

The caller supplies the actual UDP peer address. Username and password use the ASCII [ICE](glossary.md#ice) alphabet; username also permits `:`. Replies encode IPv4 only. Required attributes outside this subset are rejected. This does not handle ICE roles, nomination, timers, or errors.

Shell/awk handles wire data; `/usr/bin/openssl` computes keyed digests. It is the existing macOS LibreSSL 3.3.6 binary (1,704,416 bytes), using OS libssl, libcrypto, TrustEvaluationAgent, and libSystem. No install or new C.

`dash test/stun-reply.sh` checks the RFC request, response fields and digest, wrong keys/names, invalid endpoints, changed MACs, and ignored attributes after integrity.
