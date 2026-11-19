# uTP stream checks

Run each with dash:

- `test/utp-stream.sh`: IPv4/IPv6 duplex bytes, handshake, FIN/EOF, and payload cleanup.
- `test/utp-stream-loss.sh`: drop SYN/STATE, DATA each way, FINs, and final ACKs. Retry bytes must match; FIN counts prove ACK-loss recovery. Each pair has a 180-second guard.
- `test/utp-stream-half.sh`: the peer waits for request EOF before sending its response.
- `test/utp-stream-window.sh`: zero receive credit holds DATA for 15 seconds, then a probe resumes transfer.
- `test/utp-stream-cancel.sh`: TERM and KILL stop the socket, application workers, and blocked reader.
- `test/utp-peer.sh` and `utp-peer-force.sh`: CLI fallback/forced [µTP](glossary.md#utp); two partial peers, 40,000 checked bytes, cross-file output. Only listeners use a test adapter. HTTP tracking uses TCP.
- `test/utp-metadata.sh`: CLI fallback/forced multi-block magnet lookup.

These use our endpoints; independent interoperability is pending. [Streams](utp-stream.md) · [Listener](utp-listener.md).
