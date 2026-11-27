# DATA loss and size discovery

Three [SCTP](glossary.md#sctp) DATA retransmission timeouts without cumulative acknowledgment progress can signal an invalid [path MTU](glossary.md#path-mtu), as described in [RFC 8899 §4.3](../ref/os-transport/rfc8899.txt). Congestion can cause the same symptoms.

The reactor restarts BASE only from SEARCHING or SEARCH_COMPLETE, with live DATA and a positive peer window. It lowers new fragment sizes immediately and invalidates the old probe. ACK progress, idle periods and zero-window stalls reset the loss baseline. Disabled probing stays disabled. Ordinary DATA errors and congestion handling remain intact.

Outstanding TSNs keep their exact bytes. They still require IP fragmentation or association recovery if they exceed the new path limit.

[Sender checks](../test/rtc-sender-blackhole.awk) use real DATA timers, controlled loss, immutable retries and exact reassembly in both formats. They also cover ACK progress, zero-window stalls and disabled probing.
