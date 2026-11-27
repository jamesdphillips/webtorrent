# Datagram fragmentation control

The native [UDP](glossary.md#udp) helper uses bit 7 of the output address-length byte to forbid packet fragmentation. It clears the flag before address validation and sets Darwin IPV6_DONTFRAG on its dual-stack socket. Normal descriptors clear the option for the next send. Receive and bind descriptors stay unchanged.

The [carrier audit](../ref/os-transport/pmtu-carrier-audit.json) verifies this option for mapped IPv4 and IPv6. `dash test/datagram-df.sh` checks real sockets: small flagged bytes arrive exactly, packets above loopback MTU drop, timeout tags survive, then normal large packets arrive again. [Evidence](../ref/os-transport/datagram-df-proof.json).

OS helper declarations share `lib/native/os.h`; the C buffer remains on the heap because shcc caps each array bound at 65536. Dropped sends still leave the shared socket alive. [SCTP](glossary.md#sctp) [MTU integration](rtc-pmtu.md) is pending; this control alone does not implement discovery.
