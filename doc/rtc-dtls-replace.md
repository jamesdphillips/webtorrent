# Replacing native DTLS

The internal `browser_dtls_replace` call replaces [DTLS](glossary.md#dtls) actors while keeping the [SCTP](glossary.md#sctp) reactor, tags, key, channels and accepted data. Its caller supplies the negotiated identity, fingerprint and role after signaling and path checks. A readiness marker gates further SCTP processing.

Plaintext output offsets and total frame counts continue. A separate wire ordinal restarts for the new encryption context. New channel IDs follow the new client/server role; existing channels retain their IDs.

[Native checks](../test/rtc-dtls-replace.sh) force old ciphertext to drop, then verify retransmission, two handoffs, new certificates, role reversal and duplex bytes on retained [TCP](glossary.md#tcp)/[ICE](glossary.md#ice) paths in both shells. [SDP](glossary.md#sdp) identity negotiation remains [open](sctp-work.md).

[RFC 8841 §10.5](../ref/os-transport/rfc8841.txt) requires SCTP state to survive replacement of its DTLS association.
