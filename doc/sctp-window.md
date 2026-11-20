# Windowed sender prototype

The [SCTP](glossary.md#sctp) [sender](sctp-send.md) retains 64 chunks of at most 1024 payload bytes. Flight accounting excludes gap-acknowledged data; storage remains until cumulative ACK. It handles withdrawn gap ACKs, fast recovery, congestion backoff and responsive zero-window probes.

The reactor sends at most four packets per pump, retries first, and delays small-credit fragments by one retry interval. Acknowledging unsent data produces a Protocol Violation ABORT before broker shutdown.

Both shells pass two-loss, duplicate, full-buffer, lost-credit, cookie and cancellation checks. [Safari IPv4 proof](../ref/os-transport/safari-sctp-window-proof.json) verifies 40000 bytes with a peak of 19 retained chunks. This count includes gap ACKs, not just network flight.

An IPv6 run fails before readiness; a traced retry [verifies 40000 bytes](../ref/os-transport/safari-sctp-window-v6-proof.json). That stall is unexplained. SCTP/CLI integration remains open. [Runs](../ref/UPSTREAM).
