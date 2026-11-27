# SCTP idle reachability

The [SCTP](glossary.md#sctp) reactor sends idle heartbeat probes after 30 seconds plus a jittered [RTO](glossary.md#rto). New DATA defers idle probes. A pending probe has its own deadline. Loss backs off the shared path RTO to at most 60 seconds and increments the DATA/reset error count; the eleventh consecutive error aborts the association.

Only the current opaque token acknowledges a probe. A valid ACK samples [RTT](glossary.md#rtt) and clears errors when no DATA remains outstanding. Duplicate and stale ACKs do not renew reachability. Probes stop after SHUTDOWN or SHUTDOWN ACK. Requests are echoed from COOKIE-ECHOED onward after bounds checks.

[RFC 9260 §8](../ref/os-transport/rfc9260.txt) defines these rules. `dash test/rtc-heartbeat-pair.sh` drives real reactors with controlled time, 12 successful idle rounds, binary delivery and a blackhole. [Evidence](../ref/os-transport/sctp-heartbeat-proof.json). This is idle supervision; path-MTU probing remains separate.
