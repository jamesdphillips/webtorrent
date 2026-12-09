# Ordered channel messages

The early [SCTP](glossary.md#sctp) reactor accepts channel open, text/binary send and delivery-consumed commands. It handles arbitrary UTF-8 labels, empty messages, fragmentation and per-stream ordering. The saved Safari probe uses a separate adapter.

Limits: 64 channels, 65536-byte messages, 128 send slots/131072 bytes with 1024 bytes reserved for control, and 64 delivery slots/131072 bytes plus a 65536-byte receive cache. Consuming a delivery releases credit. Zero-window probes recover a lost credit update; DATA still has one outstanding fragment.

Both shells pass four channels, loss/duplicates, full buffers and closed-window probes. These historical framed-file checks predate the [current sender](rtc-sender.md), [reset](rtc-reset-pair.md) and [CLI/browser transfers](browser.md). [Run records](../ref/UPSTREAM) · [Setup](sctp-association.md) · [Ports](sctp-ports.md).
