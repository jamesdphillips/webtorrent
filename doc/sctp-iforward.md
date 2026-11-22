# Interleaved partial reliability

The [SCTP](glossary.md#sctp) receipt prototype accepts I-FORWARD-TSN after the caller enables negotiated partial reliability. The caller checks the packet checksum and verification tag first.

`sctp_irx_forward` returns 1 applied, 2 stale or -1 invalid. It validates every entry before mutation, advances receipts, drops skipped partial messages and refunds their bytes. Complete stranded messages remain deliverable. It keeps other streams' partial messages: fragment order cannot be inferred from transmission numbers.

Use `sctp_irx_forward_take` to deliver before advancing pending skip floors. Late skipped fragments receive receipts without being buffered or delivered again. Obsolete skip markers expire before they can shadow a later message-number cycle. Cleanup walks stored fragments, including sparse sets.

Run `dash test/sctp-iforward.sh`. Tests are file-only; live sender, capability binding, reset and channel integration remain open. [Receipt API](sctp-interleaving.md).
