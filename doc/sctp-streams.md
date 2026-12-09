# Channel byte streams

The private [SCTP](glossary.md#sctp) adapter connects stdin/stdout to one reliable ordered channel. A reader stages 4096 bytes; a separate writer holds one delivery until stdout accepts it. Only then is receive credit released. Send rejection retries without dropping bytes. Owned jobs retire after TERM/KILL with blocked input or output.

Both shells transfer 40000/70001 duplex bytes with loss/duplicates. The production torrent seed worker and download transfer loop also exchange two hash-checked pieces, exactly 40000 bytes, through the adapter. The fixture replaces dialing and supplies tasks; it does not run the full CLI.

These historical framed-file brokers drained input EOF without signaling remote EOF. [Current streams](rtc-stream-reset.md) include reset and shutdown; [actual CLI/browser transfers](browser.md) cover integration. [Run records](../ref/UPSTREAM) · [Messages](sctp-messages.md).
