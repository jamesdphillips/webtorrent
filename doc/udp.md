# UDP pipes

The [transport pipe](transport-io.md) also offers plain UDP. Use `-` as the configure callback name to select it. The other callback names remain required; identity and fingerprint inputs are unused. This mode has no encryption or authentication.

Append `LOCAL_HOST LOCAL_PORT` to either mode to bind a local address. Each pipe has one fixed remote peer; this is not a general UDP listener or a full [ICE](glossary.md#ice) agent.

`dash test/udp.sh` checks binary datagrams, boundaries, replies, and bad framing between bound loopback ports. `dash test/dtls-relay.sh` forwards encrypted datagrams through two plain UDP pipes while a third pipe runs DTLS. Mutual identity and binary payload checks still pass. All three processes use the same 38,752-byte executable and OS libraries.

The [port-sharing router](udp-route.md) separates STUN and DTLS. A [limited Safari exchange](browser.md) passes; general path selection is pending. [Sources](../ref/SOURCES).
