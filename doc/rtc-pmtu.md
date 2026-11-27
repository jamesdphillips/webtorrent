# Path MTU work

[Path MTU](glossary.md#path-mtu) discovery is still missing. [RFC 8899 §6.2.3](../ref/os-transport/rfc8899.txt) updates [SCTP](glossary.md#sctp) over [DTLS](glossary.md#dtls) probing: use HEARTBEAT plus [PAD](../ref/os-transport/rfc4820.txt), account for encryption headers and discount failed size probes from peer-failure counts. Idle heartbeat loss remains separate.

The [carrier audit](../ref/os-transport/pmtu-carrier-audit.json) finds that DTLS uses a loopback proxy; the separate native UDP helper sends network packets. Fragmentation control must reach that socket. Loopback probes with production buffers deliver 20000/60000 bytes when fragmentation is allowed and reject those sizes with Darwin's no-fragment option, on IPv6 and mapped IPv4. This proves a kernel capability, not PMTU discovery.

Next: carrier control, path epochs, probe loss, blackholes and limits for new chunks, with intact outstanding retransmissions. [RFC 4821](../ref/os-transport/rfc4821.txt).
