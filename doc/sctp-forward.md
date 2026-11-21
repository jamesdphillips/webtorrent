# Forward and unordered receive

Load `core/bytes.awk` and `sctp/{packet,message,rx,reassemble,rx-unordered,sack,forward-receive,forward-trim}.awk` from `lib/`.

After `sctp_rx_init`, set `s["unordered"]=1` to accept unordered DATA. `sctp_rx_take_unordered(s,SID,out)` returns length, zero if incomplete or -1 on conflict. Ordered delivery still uses `sctp_rx_take`.

Set `s["pr"]=1` only after negotiation. `pr_rx_packet(s,p,N,AT)` requires an authenticated, CRC-valid association packet. It returns 1 for advance, 2 for stale control, -1 for malformed input. Use `pr_rx_take` for ordered delivery so complete stranded messages precede sequence skips. Partial fragments release storage; receipt markers preserve gaps.

Run `dash test/sctp-partial.sh`. [Policies and browser proof](sctp-partial.md) · [Deferred DATA](sctp-defer.md).
