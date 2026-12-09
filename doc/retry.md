# DATA retries

`lib/sctp/tx.awk` (load `lib/core/{bytes,rto}.awk` first) tracks one [SCTP](glossary.md#sctp) DATA chunk of at most 1024 bytes. The caller supplies [monotonic milliseconds](clock.md), saves the packet and resends on retry events. Delay starts at one second, doubles to 60 seconds, and allows ten retries.

Cumulative ACKs stop retries. Old/future ACKs are ignored. [RTT samples](rto.md) exclude retransmitted chunks.

Zero credit blocks ordinary DATA. The optional fifth `sctp_tx_start` argument permits one probe only at zero credit; callers wait one RTO first. Responsive SACKs reset its error count while delay keeps backing off. Unanswered probes still fail. `dash test/sctp-probe.sh` checks both paths and resumed credit. See RFC 9260 §6.1 in [saved sources](../ref/SOURCES).

The [Safari probe](browser-check.md) supports `DROP_DATA_ONCE=yes`; loss recovery delivered once and verified the reply. The [current sender](rtc-sender.md) has native gap-ACK, congestion and pipeline checks.
