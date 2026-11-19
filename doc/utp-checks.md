# uTP stream checks

Run each with dash:

- `test/utp-stream.sh`: IPv4/IPv6 duplex bytes, handshake, FIN/EOF, and payload cleanup.
- `test/utp-stream-loss.sh`: drop SYN/STATE, DATA each way, FINs, and final ACKs. Retry bytes must match; FIN counts prove ACK-loss recovery. Each pair has a 180-second guard.
- `test/utp-stream-half.sh`: the peer waits for request EOF before sending its response.
- `test/utp-stream-window.sh`: zero receive credit holds DATA for 15 seconds, then a probe resumes transfer.
- `test/utp-stream-cancel.sh`: termination stops the socket, application workers, and a blocked reader.
- `test/utp-peer.sh`: a private test adapter runs the existing CLI torrent workflow over [µTP](glossary.md#utp). Two partial peers supply 40,000 checked bytes across output-file boundaries. HTTP tracking uses TCP.

These use our endpoints, not an independent µTP implementation. The adapter is a proof for pending production transport selection. [Stream contract](utp-stream.md).
