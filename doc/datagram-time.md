# Datagram arrival time

The native socket helper captures [monotonic](glossary.md#monotonic-clock) microseconds immediately after `recvfrom`, using the existing clock call. Each incoming 28-byte address carries the low 32 bits in native byte order: offsets 8–11 for IPv4, 4–7 for IPv6. The initial local-address frame retains zero there.

`udp_packet` extracts `udp_received` and clears these bytes from normalized `from` and `packet` records. IPv4 mapping and IPv6 flow-info clearing prevent metadata from entering outgoing IP headers. Direct raw-address replies also work.

This distinguishes network arrival from later shell processing. Protocol timers still use full monotonic milliseconds; [µTP](glossary.md#utp) delay feedback uses the wrapped arrival value.

`dash test/datagram-time.sh` delays application decoding by 300 ms, checks arrival against clocks around native header receipt, and tests both address families and reply forms. [Framing](datagram.md).
