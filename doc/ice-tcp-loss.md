# TCP loss and consent model

The private [TCP](glossary.md#tcp) model extends the [ICE checklist prototype](ice-tcp-core.md). Socket loss withdraws its path, checks and [consent](glossary.md#consent), while other sockets and transports keep their work. Reconnect requires fresh validation and nomination; a passive endpoint waits for an incoming connection.

Consent requires successful ICE response evidence for that socket and generation. Reusing an address, port or old transaction ID cannot transfer consent. Reconnect cannot revive expired or revoked credentials, and closing early does not remove the original expiry deadline.

The [proof](../ref/os-transport/ice-tcp-loss-proof.json) pins private modules and both-shell results: 793 TCP and 3060 existing assertions each. These are file-only checks; production is unchanged. [Controller events](ice-tcp-agent.md) have separate checks; native owners, routing and live TCP transfers still need integration. Source reduction remains a promotion gate.
