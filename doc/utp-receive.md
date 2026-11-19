# uTP receive buffer

The [µTP](glossary.md#utp) receiver retains at most 64 KiB across an ordered byte ring and out-of-order packets. Forward gaps are limited to 1,024 packet numbers. `utp_rx_put` takes decoded, source-bound DATA/FIN after control validation. Duplicate packets cannot replace stored bytes.

Contiguous retained packets advance the cumulative ACK. `utp_rx_header` synchronizes session ACK/window fields and builds selective ACKs for gaps. Receive credit includes unread ordered bytes. `utp_rx_take` frees credit as bytes are read; EOF appears only after all bytes through FIN are delivered.

Valid selectively acknowledged packets are never evicted for space. FIN can discard held packets beyond its final sequence; a rejected FIN changes no packet receipt state. FIN payload bytes precede EOF.

Run `dash test/utp-receive.sh` and `dash test/utp-reorder.sh`. Checks cover pressure, ring wrap, binary bytes, changed duplicates, FIN, and real IPv4/IPv6 gap ACKs and window updates. [Scope](utp.md).
