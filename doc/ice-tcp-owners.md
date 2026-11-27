# Native TCP owners

The [TCP](glossary.md#tcp) owners connect the [controller prototype](ice-tcp-agent.md) to real active/passive sockets. Sixteen cases cover both shells, address families, [ICE](glossary.md#ice) roles and nomination policies. Each verifies checks, peer closure, a changed-port reconnect, retained restart and 196605 binary bytes each direction. Media is rejected before [consent](glossary.md#consent).

Eight stalled-peer cases verify explicit cancellation and actual-clock expiry. The tracked writer retires and the listener port rebinds. No C change is needed.

The [checkpoint proof](../ref/os-transport/ice-tcp-owners-proof.json) pins private modules, bytes and scope; its media frames are synthetic. The CLI now uses the owners through the [integrated transport](ice-tcp-route.md).
