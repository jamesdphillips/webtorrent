# Ordered receive

The [SCTP](glossary.md#sctp) receiver separates receipt markers from held payloads. One stream may pass a gap on another. Stream sequences wait for their turn; fragments wait until complete. Delivered data is never delivered again.

Load `rx.awk`, `rx-unordered.awk`, `reassemble.awk` and `sack.awk` from `lib/sctp/` after the byte/message codecs. Initialize state, validate packet CRC/tag, then call `sctp_rx_put`. `sctp_rx_take` returns one message and frees its payload. `sctp_rx_sack` reports cumulative receipt, gaps, duplicates, and free bytes within a packet budget.

Buffers are bounded to 64 KiB; gap offsets to 65535. Under pressure, held high chunks may be revoked to admit a missing earlier chunk. Delivered gap receipts stay recorded; held bytes below the cumulative ACK are never revoked. The caller handles errors, ACK timing and application drain.

`dash test/sctp-rx.sh` checks this ordered baseline. The reactor also enables [unordered and forward receive](sctp-forward.md).
