# TURN TLS identity

[TURN](../doc/glossary.md#turn) `transport=tcp` is an unencrypted [TCP](../doc/glossary.md#tcp) connection to the relay server. `transport=tls` encrypts that connection with [TLS](../doc/glossary.md#tls).

For TLS, `server` still gives numeric endpoints. Put the expected certificate name in `server-name`; the OS checks its trust policy and that name, independently of the numeric destination. OS certificate checks may contact certificate-status services.

There is no TURN TLS pin option (a fixed certificate digest). [WebRTC](../doc/glossary.md#webrtc) peer [DTLS](../doc/glossary.md#dtls) uses the fingerprint in its session description separately; TURN credentials do not replace either identity check.

An authenticated redirect can name a new server certificate identity; otherwise the configured name stays in use. A changed numeric address alone does not replace the expected name.

[Configuration files](turn.md) · [Full profile](profiles.md)
