# DATA retries

`lib/sctp/tx.awk` (load `lib/core/rto.awk` first) tracks one [SCTP](glossary.md#sctp) DATA chunk, at most 1024 payload bytes. The caller supplies [monotonic milliseconds](clock.md), saves the packet, and resends it on a retry event. Delay starts at one second, doubles on expiry, and caps at 60 seconds. Ten retries may precede failure.

Cumulative ACKs stop retries. Old/future ACKs are ignored; zero window credit blocks new DATA. Round-trip samples exclude retransmitted chunks. Samples use [shared RTT weights](rto.md). Tests cover saved bytes, precise deadlines, duplicate ACK fields, malformed SACKs, window credit, and sequence wrap.

Set `DROP_DATA_ONCE=yes` for the [Safari probe](browser-check.md). It withholds the first binary DATA before encryption. The loss test passed with two retries, one browser delivery, and a checked reply.

This is a conservative sender. Gap ACKs, handshake timers, congestion growth, zero-window probes, and full receive/fragment logic remain pending.
