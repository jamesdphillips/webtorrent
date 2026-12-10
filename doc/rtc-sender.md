# Application sender check

Run `dash test/rtc-sender.sh` to drive the production queue, [SCTP](glossary.md#sctp) sender, weighted scheduler and packet emitter against the receipt library. The fixture supplies an established association and replaces reset/inbox boundaries; it does not prove negotiation or reset.

Checks cover weighted byte shares in I-DATA and ordinary DATA, unequal message costs, contiguous DATA fragments, late flows, a full queue, flow credit, immutable retry, abandonment and reliable [DCEP](glossary.md#dcep). Exact bytes and per-stream order survive reordering; ordered/unordered counters wrap independently. Local OPEN advertises priority 256; remote priorities reach the scheduler and zero maps to weight 1.

[Startup](sctp-capabilities.md) negotiates I-DATA. [DATA proof](../ref/os-transport/data-wfq-proof.json) · [Receipt/reset](rtc-receive.md) · [Sender state](sctp-isend.md) · [Scheduler](sctp-wfq.md) · [Budget](sctp-irx-budget.md).
