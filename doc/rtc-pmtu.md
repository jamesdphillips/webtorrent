# Path MTU discovery

Direct [UDP](glossary.md#udp) [SCTP](glossary.md#sctp) paths use [HEARTBEAT plus PAD](sctp-heartbeat.md) probes. The [DTLS mapper](dtls-mapping.md) identifies their encrypted datagrams. Only those packets get [fragmentation control](datagram-df.md); the worker learns a size only after a full packet report and matching acknowledgment on the current path.

The interface MTU bounds search. DTLS payloads gain 28 bytes for IPv4/UDP or 48 for IPv6/UDP. Base/minimum targets fit 1200/576 IP bytes with SCTP alignment. [States and timers](sctp-pmtu-state.md) follow [RFC 8899 §6.2.3](../ref/os-transport/rfc8899.txt).

Path changes and consent pauses invalidate probes. New paths reset congestion credit. [New DATA chunks](sctp-data-mtu.md) shrink; old TSNs retain their bytes and allow fragmentation. Probe losses do not charge peer-failure counters.

[DATA-loss triggers](rtc-pmtu-blackhole.md) restart search. [Control budgets](rtc-control-mtu.md) bound reports. [Relay work](turn-df.md) remains open.
