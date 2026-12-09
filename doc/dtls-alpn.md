# DTLS protocol labels

[WebRTC](glossary.md#webrtc) identifies its [DTLS](glossary.md#dtls) session with [ALPN](glossary.md#alpn). [RFC8833](../ref/os-transport/rfc8833.txt) defines `webrtc` and `c-webrtc`; both describe data channels. Media confidentiality does not extend to their file payloads.

The native OS client offers both labels; its server prefers `webrtc`. A peer without ALPN keeps legacy `webrtc` behavior. An unsupported offer fails before readiness or plaintext. Named [TLS](glossary.md#tls) connections keep their own server-name/trust configuration.

Run `dash test/dtls-alpn.sh` with an installed OpenSSL supporting `-msgfile`; `DTLS_OPENSSL` selects it. Independent Hello traces check both labels, preference, mismatch and fallback over both IP families. Binary records verify the result. [Proof](../ref/os-transport/dtls-alpn-proof.json) · [OS API](../ref/os-transport/dtls-alpn-api.json).

Authored C stays below8192 bytes. [Current scope](rtc-work.md).
