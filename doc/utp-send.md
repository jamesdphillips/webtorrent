# uTP sender prototype

The [µTP](glossary.md#utp) sender bounds queued bytes and 1,024 packet slots. Callers keep queued payloads immutable. `utp_tx_queue` reserves DATA/SYN/FIN sequences; FIN forbids later data.

`utp_tx_ack` takes decoded, source-bound control after session validation. It rejects future and unsent ACKs, retains SACK knowledge, releases completed prefixes, updates peer credit, and samples unretried packets with the shared [RTT estimator](rto.md). [Arrival timing](utp-time.md).

`utp_tx_poll` takes monotonic milliseconds and an external congestion window. It returns a sequence, -1 to wait, or -2 on failure. Loss triggers fast or timed retries, backoff, and a ten-retry bound. No congestion algorithm is supplied.

Run `dash test/utp-send.sh`, `dash test/utp-send-stream.sh`, and `dash test/utp-loss.sh`: vectors, a 64 KiB lossy stream, and IPv4/IPv6 UDP loss recovery. The stream loses FIN and its final ACK too. The socket proof uses a fixed window. [Remaining scope](utp.md).
