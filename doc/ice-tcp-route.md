# TCP transport checkpoint

The private [ICE](glossary.md#ice)-TCP prototype binds owned sockets to checks, replies, consent and [DTLS](glossary.md#dtls)/[SCTP](glossary.md#sctp). TCP-only descriptions prevent UDP fallback. CLI tests verify v2 metadata, hash layers, 40000 payload bytes and graceful shutdown. Selected sockets must match consent and DTLS endpoints.

The [route proof](../ref/os-transport/ice-tcp-route-proof.json) records an earlier parallel failure. [Reduction checks](../ref/os-transport/ice-tcp-clean-proof.json) pass with the polling fix. [Restart checks](../ref/os-transport/ice-tcp-restart-proof.json) pass in both shells and over IPv6: old sockets survive signaling, new sockets are selected, association identity stays fixed and old owners retire.

TCP stays private. A [registry cleanup fix](../ref/os-transport/tcp-retire-proof.json) awaits live checks. Mixed carriers, concurrent pairs, continuous payload during nomination and independent browser checks remain. [Gathering](ice-tcp-gather.md).
