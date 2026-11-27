# PMTU state calls

All times are monotonic milliseconds. [SCTP budgets and scope](sctp-pmtu-state.md).

- `sctp_pmtu_init(s,min,base,max,epoch,now)` starts BASE after connectivity. Sizes are aligned multiples of four from 32 through 4096.
- `sctp_pmtu_tick(s,now)` returns a candidate size, zero while waiting, or -1 for invalid time.
- `sctp_pmtu_probe(s,size,now,delay)` starts an attempt and returns its fresh token. Delay is 16000..60000 (default 16000).
- `sctp_pmtu_wire(s,epoch,token,bytes,df,now)` binds a full packet report. DF must be 1; 0 or conflicting sizes disable probing.
- `sctp_pmtu_ack(s,epoch,token,now)` confirms a reported attempt before its deadline.
- `sctp_pmtu_path(s,min,base,max,epoch,now)` resets budgets for a newer path epoch.
- `sctp_pmtu_restart(s,now)` restarts BASE after detected size loss or renewed connectivity. `sctp_pmtu_disable(s,now)` cancels probing.

Except tick, calls return zero on rejection. `mtu-wire` zero marks an unconfirmed fallback; `mtu` is the SCTP byte budget.
