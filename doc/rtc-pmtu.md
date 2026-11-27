# Path MTU discovery

[SCTP](glossary.md#sctp) uses [HEARTBEAT plus PAD](sctp-heartbeat.md) probes. The [DTLS mapper](dtls-mapping.md) identifies encrypted datagrams. Only probes receive [fragmentation control](datagram-df.md); growth requires a full packet report and matching acknowledgment on the current path.

Direct [UDP](glossary.md#udp) reports add 28 IPv4/UDP or 48 IPv6/UDP bytes to the ciphertext. The interface MTU bounds search. Base/minimum targets fit 1200/576 IP bytes with SCTP alignment. [Relay accounting](rtc-relay-pmtu.md) includes encapsulation and disables search where a hop may fragment.

Path changes and consent pauses invalidate probes and reset congestion credit. [New DATA](sctp-data-mtu.md) shrinks; old TSNs retain their bytes and allow fragmentation. Disabling search applies the minimum budget immediately.

[States](sctp-pmtu-state.md) · [DATA-loss triggers](rtc-pmtu-blackhole.md) · [Control budgets](rtc-control-mtu.md)
