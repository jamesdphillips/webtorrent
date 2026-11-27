# Interleaved message receipt

This [SCTP](glossary.md#sctp) prototype stores [I-DATA](glossary.md#message-interleaving) fragments and receipts together.

`sctp_irx_init` bounds streams, bytes and slots. After packet checksum/tag checks, `sctp_irx_put` returns 1 stored, 2 duplicate, 0 capacity/window refusal, or -1 invalid identity. Storage precedes receipts. Failed admission preserves receipts and credit. Eviction revokes only non-cumulative payload; delivery retains gap receipts. `sctp_irx_take` returns a complete ordered/unordered message and refunds its bytes. The existing receipt encoder writes acknowledgements.

The wire codec uses `message.awk`. Run `dash test/sctp-irx.sh`. [Buffer limits](sctp-irx-budget.md).

The channel reactor does not negotiate this prototype. Live receive/reset binding and full multi-stream buffer progress remain. [Reset storage](sctp-irx-reset.md) and [sender scheduling](rtc-sender.md) have separate checks.
