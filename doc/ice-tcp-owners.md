# Native TCP owners

Private [TCP](glossary.md#tcp) owners connect the [controller prototype](ice-tcp-agent.md) to real active/passive sockets. Sixteen cases cover both shells, address families, [ICE](glossary.md#ice) roles and nomination policies. Each verifies checks, peer closure, a changed-port reconnect, retained restart and 196605 binary bytes each direction. Media is rejected before [consent](glossary.md#consent).

Eight stalled-peer cases verify explicit cancellation and actual-clock expiry. The tracked writer retires and the listener port rebinds. No C change is needed.

The [proof](../ref/os-transport/ice-tcp-owners-proof.json) pins private modules, bytes and scope. Media frames are synthetic. Production is unchanged; candidate [SDP](glossary.md#sdp), selected routing, [DTLS](glossary.md#dtls)/[SCTP](glossary.md#sctp), production listener limits, concurrent pair instances and source reductions remain.
