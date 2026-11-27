# Interleaved reset storage

The [SCTP](glossary.md#sctp) receipt library holds fragments beyond a stream's deferred-reset cutoff in a separate generation. Old and new ordered/unordered messages may reuse MID zero without sharing indexes. Receipts and byte credit still describe both generations.

After `sctp_rx_defer`, call `sctp_irx_reset`: 1 resets both MID counters, 0 waits for old payload to drain, -1 rejects invalid state or a cutoff not yet cumulatively received. Held messages stay hidden. `sctp_irx_release` publishes them and returns their fragment count, without freeing credit. Partial-reliability skips affect the proper generation; stale skips ignore old MID values. Empty resets and repeated generation reuse are supported.

Run `dash test/sctp-irx-reset.sh`. Checks cover bytes, wraps, eviction, retransmission, skip floors and metadata bounds. [Reactor checks](rtc-receive.md) cover binding. Admission and negotiation remain; I-DATA stays disabled. [Rules](../ref/os-transport/rfc8260.txt), §2.3.2.
