# DATA packet budgets

`sctp_send_mtu(state,bytes)` sets the [SCTP](glossary.md#sctp) budget for future DATA or I-DATA packets. Bytes include the common header; values must be multiples of four from 36 through 4096. The sender subtracts headers and caps payload at 1024 bytes. Invalid calls leave state unchanged.

The reactor accepts internal `data-mtu time bytes` events while established. Its scheduler recalculates service before allocating new fragments. Existing [TSNs](glossary.md#message-interleaving), bytes, flight and congestion credit remain intact; retransmissions may exceed the new budget. Their transport must allow fragmentation. The update changes future congestion increments, not path-change recovery.

[Checks](../test/rtc-sender-mtu.awk) cover shrink, immutable retry, exact reassembly and invalid bounds in both formats. [Probe discovery](rtc-pmtu.md) still needs runtime wiring. [RFC 8261 §§5–6](../ref/os-transport/rfc8261.txt) describes fragmentation and path changes.
