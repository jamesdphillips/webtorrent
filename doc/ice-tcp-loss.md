# TCP loss and consent model

The [TCP](glossary.md#tcp) model extends the [ICE checklist prototype](ice-tcp-core.md). Socket loss withdraws its path, checks and [consent](glossary.md#consent), while other sockets and transports keep their work. Reconnect requires fresh validation and nomination; a passive endpoint waits for an incoming connection.

Consent requires successful ICE response evidence for that socket and generation. Reusing an address, port or old transaction ID cannot transfer consent. Reconnect cannot revive expired or revoked credentials, and closing early does not remove the original expiry deadline.

The [checkpoint proof](../ref/os-transport/ice-tcp-loss-proof.json) pins private modules and both-shell results: 793 TCP and 3060 existing assertions each. These were file-only checks. The [controller](ice-tcp-agent.md) and native owners now join the CLI through the [integrated transport](ice-tcp-route.md).
