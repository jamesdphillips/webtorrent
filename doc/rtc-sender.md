# Application sender check

Run `dash test/rtc-sender.sh` to drive the production application queue, [SCTP](glossary.md#sctp) sender, weighted scheduling and packet emitter against the receipt library. The test supplies an established association and replaces reset and inbox boundaries; it does not prove negotiation or reset behavior.

Checks cover weighted stream service, exact interleaved binary messages, variable-size fragments, immutable retries, blocked allocation, cancellation cleanup and separate ordered/unordered message counters including wrap. Local DCEP OPEN advertises normal priority 256; remote priorities reach the scheduler, with zero mapped to weight 1. Ordinary DATA is checked too.

The runtime can encode the I-DATA path, but startup still leaves interleaving disabled. Capability binding, receive/reset integration and admission guarantees remain. [Sender state](sctp-isend.md) · [Scheduler](sctp-wfq.md) · [Receive budget](sctp-irx-budget.md).
