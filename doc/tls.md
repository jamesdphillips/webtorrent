# TLS stream mode

The internal transport helper accepts `HOST PORT tls dtls_verify dtls_state dtls_receive -`. It uses [TLS](glossary.md#tls) over TCP with the OS default trust policy and the endpoint's server name. It does not load the DTLS identity or pin and does not install a custom certificate verifier. No trust store changes.

Input and output use the [pipe framing](transport-io.md), with stream chunks of 1–4096 bytes. Chunk boundaries carry no application meaning. A zero output length marks transport end/error; the parent must close input and supervise the child. Initial connection setup is bounded to ten seconds. This is not a standalone download engine or public CLI verb.

`dash test/tls.sh` proves local untrusted-certificate rejection despite a matching DTLS pin. Public-network positive, wrong-host, expired and self-signed checks live in the private WebSocket prototype. See [source records](../ref/UPSTREAM) for their scope. This does not yet connect WebTorrent trackers.
