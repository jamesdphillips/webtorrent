# STUN reply

Internal `script/reply-stun USERNAME PASSWORD PEER_IPV4 PEER_PORT` reads one [STUN](glossary.md#stun) packet, at most4096 bytes, and emits a64-byte authenticated Binding success. The caller supplies the actual peer address. Username, keyed digest and fingerprint must pass; failure emits nothing.

The shared packet filter handles [HMAC](glossary.md#hmac) and fingerprint work. Its child runs behind an interruptible wait; the parent captures stdin on fd6 before launch. Guards watch both the outer owner and immediate parent. TERM retires a paused digest job and leaves its caller alive.

This responder retains nonempty ASCII keys and IPv4 replies; it does not handle [ICE](glossary.md#ice) roles, nomination, timers or errors. Full ICE uses its own credential rules.

Run `dash test/stun-reply.sh`, `dash test/stun-reply-contract.sh` and `dash test/stun-reply-cancel.sh`. [Proof and limits](../ref/os-transport/stun-reply-share-proof.json).
