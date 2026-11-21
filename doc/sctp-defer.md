# Deferred receive data

Load `sctp/rx-defer.awk` with the [receiver modules](sctp-forward.md). This opt-in [SCTP](glossary.md#sctp) API supports stream reset; it does not negotiate or complete reset itself.

`sctp_rx_defer(s,SID,LAST)` returns 1 after fixing a stream's boundary. Later DATA uses the normal bounded cache, receipt markers and advertised credit, but has no delivery indexes. Earlier DATA and other streams keep their normal behavior. Gap reclamation can revoke held receipt safely.

Drain old messages and apply the new incoming stream sequence before `sctp_rx_release(s,SID)`. It publishes held indexes atomically and returns the chunk count, or -1 for old payload or conflicting sequence/layout. Held bytes remain charged until delivery. A caller must handle release failure before resuming the stream.

`dash test/sctp-defer.sh` checks wire acknowledgments, full 64 KiB storage, wrap, reneging and ordered/unordered release. [Reset prototype](sctp-reset.md).
