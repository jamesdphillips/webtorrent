# ICE over TCP

The CLI gathers active/passive [TCP](glossary.md#tcp) candidates alongside [UDP](glossary.md#udp). [ICE](glossary.md#ice) ties owned sockets to checks, consent and [DTLS](glossary.md#dtls)/[SCTP](glossary.md#sctp). TCP-only descriptions prevent UDP fallback; selected sockets must match consent and DTLS endpoints.

Run `dash test/rtc-tcp.sh` for model, listener, cancellation, mixed-carrier restart and concurrent CLI checks. [Staging evidence](../ref/os-transport/tcp-stage-proof.json) covers an IPv6 restart and verified40000-byte download, including old registries. [Concurrent shutdown](../ref/os-transport/tcp-eof-proof.json) checks also pass. [Reductions](../ref/os-transport/ice-tcp-clean-proof.json) retain earlier private results.

Continuous payload during nomination and independent browser/NAT checks remain unproved. Native gathering does not advertise simultaneous-open reuse; later association changes remain unsupported. [Gathering](ice-tcp-gather.md) · [Descriptions](ice-tcp-sdp.md).
