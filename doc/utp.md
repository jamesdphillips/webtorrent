# uTP wire prototype

The [µTP](glossary.md#utp) codec follows saved [BEP 29 and primary libutp](../ref/SOURCES). `utp_encode` writes a byte array; `utp_decode` reads one and returns header fields, payload bounds, and selective-ACK offsets. Unknown extension headers are skipped; malformed bounds and known extension widths fail. `utp_sacked` checks the reverse-bit-order mask across 16-bit sequence wrap.

Run `dash test/utp-wire.sh`. Independent hex vectors cover SYN, STATE, binary DATA, selective ACKs, extension chains, unsigned field limits, and malformed packets. Load `lib/core/bytes.awk` before `lib/utp/wire.awk`.

This is a [prototype](glossary.md#prototype), not CLI µTP support. Connection state, loss recovery, byte buffering, congestion control, and torrent integration remain pending. [UDP boundary](datagram.md) · [Peer scope](peers.md).
