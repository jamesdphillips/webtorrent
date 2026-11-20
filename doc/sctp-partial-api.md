# Partial sender calls

Load the [sender modules](sctp-send.md). Policies require negotiated support: `pr_send_init(s,FIRST,WINDOW,NOW)` enables it. `pr_send_queue(s,ID,POLICY,VALUE,NOW)` registers IDs 0..127: policy 0 reliable, 1 retry count, 2 lifetime in milliseconds. Reliable VALUE is zero. Queueing fixes lifetime.

`pr_send_start(s,ID,BYTES,NOW,PROBE,SID,SSN,ORDERED,LAST)` returns a slot, -1 to wait or -2 if abandoned. Caller retains bytes. Fields freeze on first transmission; LAST ends assignment. Only one fragmented message may be under construction.

Run `pr_send_tick(s,NOW)` and `pr_send_emit(s,out,SOURCE,DEST,TAG,NOW,BUDGET)` before DATA. The latter returns packet length or zero. `pr_send_retry(s,SLOT,NOW)` returns 0 wait, 1 retransmit, 2 abandoned. Callers drop cancelled queued bytes too. `pr_send_close(s,ID)` frees completed metadata after cumulative acknowledgment of all assigned TSNs. [Receiver](sctp-forward.md) · [Proof](sctp-partial.md).
