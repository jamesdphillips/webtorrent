# Ordered channel messages

The private [SCTP](glossary.md#sctp) reactor accepts channel open, text/binary send and delivery-consumed commands. It handles arbitrary UTF-8 labels, empty messages, fragmentation and per-stream ordering. The saved Safari probe uses a separate adapter.

Limits: 64 channels, 65536-byte messages, 128 send slots/131072 bytes with 1024 bytes reserved for control, and 64 delivery slots/131072 bytes plus a 65536-byte receive cache. Consuming a delivery releases credit. Zero-window probes recover a lost credit update; DATA still has one outstanding fragment.

Both shells pass four bidirectional channels, loss/duplicates, full buffers and repeated closed-window probes. These are running brokers over framed files, not fresh Safari or [DTLS](glossary.md#dtls) interoperability. Full sender behavior, partial reliability, reset and torrent integration remain pending. [Run records](../ref/UPSTREAM) · [Setup](sctp-association.md) · [Ports](sctp-ports.md).
