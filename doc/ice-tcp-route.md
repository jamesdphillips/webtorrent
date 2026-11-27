# ICE over TCP

The CLI gathers active/passive [TCP](glossary.md#tcp) candidates alongside [UDP](glossary.md#udp). [ICE](glossary.md#ice) ties owned sockets to checks, consent and [DTLS](glossary.md#dtls)/[SCTP](glossary.md#sctp). Selected sockets must match consent and DTLS endpoints.

Run `dash test/rtc-tcp.sh` for model, owner, cancellation, restart and concurrent CLI checks. [Full suite](default-suite.md) · [Earlier reductions](../ref/os-transport/ice-tcp-clean-proof.json).

`dash test/rtc-tcp-traffic.sh` verifies duplex binary messages before restart, during asymmetric new checks and after nomination. Both shells cover TCP-to-TCP and UDP-to-TCP, with IPv6 TCP coverage. Association identity stays unchanged and old owners retire. [Evidence](../ref/os-transport/rtc-restart-traffic-proof.json).

Sustained throughput and current independent browser/NAT checks remain unproved. Gathering does not advertise simultaneous-open reuse; later association changes remain unsupported. [Descriptions](ice-tcp-sdp.md).
