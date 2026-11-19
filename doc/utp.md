# uTP connection prototype

The [µTP](glossary.md#utp) codec and connection state follow saved [BEP 29 and primary libutp](../ref/SOURCES). Headers preserve unsigned fields, binary payload bounds, extension chains, and selective-ACK bit order. Connection IDs and packet sequences wrap at 16 bits. STATE consumes no sequence number; the first responder DATA uses its STATE sequence.

Run `dash test/utp-wire.sh`, `dash test/utp-session.sh`, and `dash test/utp-socket.sh`. The socket proof exchanges 1 KiB each way over IPv4/IPv6, drops the first STATE, manually replays SYN, and ignores a foreign-source replay. Checks cover initial ACKs, duplicate control packets, future-ACK rejection, timestamp wrap, and RESET IDs.

Callers must bind packets to the peer address and retain payload before `utp_received` advances the ACK. This [prototype](glossary.md#prototype) has no CLI µTP support. Automatic retries, queued/reordered bytes, congestion control, shutdown, and torrent integration remain pending. [UDP](datagram.md).
