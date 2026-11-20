# Sender calls

Load `core/bytes.awk`, `core/rto.awk`, `sctp/packet.awk` and `sctp/send-*.awk` from `lib/`. The [SCTP](glossary.md#sctp) sender tracks one fixed path; callers own immutable payloads and authenticated association packets.

`sctp_send_init(s,FIRST,WINDOW,NOW)` returns 1 on success. Times are monotonic milliseconds. `sctp_send_start(s,BYTES,NOW,PROBE)` returns a slot (0..63), or -1 to wait; `s[slot,"tsn"]` is its sequence number. Retain bytes until cumulative ACK frees the slot.

`sctp_send_packet(s,p,N,AT,NOW)` reads a SACK: 0 ignores, 1 updates, 2 frees cumulative slots, -2 requires ABORT. `s["freed"]` counts released slots. Save the old head to release payloads.

`sctp_send_tick(s,NOW)` returns -1 on failure, 0 to wait, 1 after marking retries. Emit `sctp_send_retry_slot(s)` first; `sctp_send_retry(s,SLOT,NOW)` returns 1 when allowed. Caller limits bursts to four packets and handles small-credit pacing.

`dash test/sctp-send.sh` · [Limits](sctp-window.md) · [Partial](sctp-partial-api.md).
