# TCP controller prototype

The [TCP](glossary.md#tcp) controller carries owned connection IDs in target, selected-path and [consent](glossary.md#consent) records. Owner events report open, ready and loss. Two controllers exchange authenticated [STUN](glossary.md#stun) messages through files, reconnect and retain a connection across [ICE](glossary.md#ice) restart.

Both shells pass 159 checks in each reused/changed-source and nomination-policy case. A dead socket releases its nomination slot. Wrong transport, missing ownership and old connection IDs cannot validate a reply.

The [checkpoint proof](../ref/os-transport/ice-tcp-agent-proof.json) pins private files and limits. Separate native UDP v2 checks verify 40000 bytes and graceful owners in both shells. Endpoint discovery passes four real IPv4/IPv6 socket checks without C changes.

The CLI now connects [native owners](ice-tcp-owners.md), candidate parsing and selected routing through the [integrated transport](ice-tcp-route.md).
