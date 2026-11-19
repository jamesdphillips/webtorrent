# uTP acknowledgment timing

`utp_tx_ack(t,h,packet,now,arrival)` accepts an optional arrival time in milliseconds. It defaults to `now`, must be nonnegative and no later than `now`, and supplies [RTT](glossary.md#rtt) samples. State-clock validation still uses monotonic `now`; an earlier network arrival cannot rewind it.

`ack_rtt` records the smallest new acknowledgment sample. Retransmitted packets supply a 50 ms congestion bound, following [primary libutp](../ref/SOURCES), while remaining excluded from the retransmission estimator. New ACK progress ends timeout backoff.

`utp_cc_ack` accepts optional `minrtt` after `now`; queue delay cannot exceed this bound. `utp_cc_window` accepts optional RTT after `now` and recomputes pacing from the last send, its size, and current window. Credit recovery therefore cannot leave a stale, overly distant deadline.

[Socket arrival capture](datagram-time.md) · [Sender](utp-send.md) · [Controller](utp-congestion.md).
