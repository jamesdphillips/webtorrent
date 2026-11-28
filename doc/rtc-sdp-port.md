# SCTP port negotiation

[SDP](glossary.md#sdp) port changes replace [SCTP](glossary.md#sctp) while retaining [DTLS](glossary.md#dtls). A changed positive offer requires a changed positive answer, or zero to decline. Port zero closes or disables SCTP; initial zero offers and answers send no SCTP handshake. A later positive offer can start an association on the retained transport.

The private API accepts `SERIAL port PORT` or `SERIAL offer PORT` for a combined [ICE](glossary.md#ice) restart. Old channel CLOSE notices must be consumed before rebinding. Reopening after zero may reuse the prior ports. Byte-stream callers fail promptly when negotiation disables SCTP.

[Tests](../test/rtc-sdp-port.sh) cover both shells, UDP/TCP, IPv6 TCP, rejected inputs and combined restarts. The [idle check](../test/rtc-sdp-port-idle.sh) enables SCTP after more than three disabled minutes. These use matching native peers. See [identity updates](rtc-sdp-identity.md) and [open work](sctp-work.md).
