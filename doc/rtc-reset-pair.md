# Live reset reactor check

Run `dash test/rtc-reset-pair.sh`; add `no` for ordinary DATA. Set `RTC_METADATA_SHELL=/bin/sh` and use `/bin/sh` for the system-shell case.

Two production [SCTP](glossary.md#sctp) workers exchange framed packets through regular files and use real cookie signing jobs. They explicitly enable reset. Holding one direction leaves binary data in flight when close is accepted. Neither peer may publish a close notice until that data is released and delivered. Both peers then close, reuse stream zero, reverse the transfer and shut down with empty queues. Recorded actors must retire.

This checks startup, message identifiers, reset, notices and shutdown together. It supplies neither [DTLS](glossary.md#dtls) nor [ICE](glossary.md#ice) and proves no browser or network interoperability. [Profile gaps](sctp-work.md) · [Reset API](sctp-reset.md).
