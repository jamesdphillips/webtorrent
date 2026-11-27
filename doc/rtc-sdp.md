# Initial SCTP settings

[SDP](glossary.md#sdp) parsing binds the peer [SCTP](glossary.md#sctp) port and message limit at startup. [RFC 8841 §5–6](../ref/os-transport/rfc8841.txt) defines both fields. Port zero disables the association and is rejected for initial setup. Missing, duplicate and malformed ports fail before settings are published.

An absent message limit means 65536 bytes; zero means unbounded. The sender caps larger or unbounded peer limits at its own 65536-byte bound. All queued messages, including setup, obey the peer limit. The byte-stream adapter sends chunks no larger than that limit or 4096 bytes.

`dash test/rtc-sdp.sh` checks grammar and defaults. [Worker checks](../test/rtc-message-limit.sh) use asymmetric limits and distinct ports. [Native checks](../test/rtc-sdp-download.sh) transfer v2 metadata and 40000 bytes with 512-byte limits. [Evidence](../ref/os-transport/sctp-sdp-proof.json).

[Live limit changes](rtc-sdp-update.md) work during ICE restart. [Other gaps](sctp-work.md).
