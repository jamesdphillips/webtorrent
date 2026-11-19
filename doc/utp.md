# uTP transport prototype

The [µTP](glossary.md#utp) codec and connection state follow saved [BEP 29 and primary libutp](../ref/SOURCES). Headers preserve binary payloads, extension chains, and selective-ACK bit order. IDs and sequences wrap at 16 bits. STATE consumes no sequence; the first responder DATA uses its STATE sequence.

Run `dash test/utp-socket.sh` for a real IPv4/IPv6 connection and 1 KiB each way. The proof drops the first STATE, manually replays SYN, and ignores a foreign-source replay. [Wire vectors](../test/utp-wire.sh) and [session checks](../test/utp-session.sh) cover wrap, duplicates, future ACKs, and RESET IDs.

The [receive buffer](utp-receive.md) retains reordered bytes, publishes gap ACKs, and holds EOF behind earlier data. Callers must bind packet sources and validate control fields before retaining payload.

The [sender](utp-send.md) and [controller](utp-congestion.md) cover queues, retries, and congestion. This [prototype](glossary.md#prototype) lacks CLI use and full shutdown.
