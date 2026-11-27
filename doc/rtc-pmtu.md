# Path MTU work

[Path MTU](glossary.md#path-mtu) discovery has a [state prototype](sctp-pmtu-state.md), pending runtime wiring. [Probe encoding](sctp-heartbeat.md) exists. [RFC 8899 §6.2.3](../ref/os-transport/rfc8899.txt) updates [SCTP](glossary.md#sctp) over [DTLS](glossary.md#dtls) probing: use HEARTBEAT plus [PAD](../ref/os-transport/rfc4820.txt), account for encryption headers and discount failed size probes from peer-failure counts. Idle heartbeat loss remains separate.

DTLS uses a loopback proxy; the separate native UDP helper owns the network socket. [Per-packet fragmentation control](datagram-df.md) now exists there. It is not yet wired to SCTP size probes. The [carrier audit](../ref/os-transport/pmtu-carrier-audit.json) records the kernel capability checks.

Next: carrier control, path epochs, probe loss, blackholes and limits for new chunks, with intact outstanding retransmissions. [RFC 4821](../ref/os-transport/rfc4821.txt).

[Large-probe carrier check](rtc-probe-carrier.md).
