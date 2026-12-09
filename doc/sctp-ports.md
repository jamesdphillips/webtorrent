# Association ports

The private [SCTP](glossary.md#sctp) reactor accepts local and peer ports, both defaulting to 5000. Setup validates them; received packets must match. INIT, cookies, DATA, SACK and HEARTBEAT replies use the association ports.

Both shells transfer four channels between ports 5001 and 65535 with DATA loss and duplicates. Each side receives one valid HEARTBEAT and two foreign-port variants. Wire checks require one reply, correct ports/tag/checksum, zero reserved flags and unchanged binary heartbeat data. This first reproduced replies with reversed ports; the fix passes.

These framed checks predate [SDP port negotiation](rtc-sdp-port.md), native DTLS roles and [current Safari transfers](browser.md). See RFC 9260 §§3.3.5–6 and 8.3 in [saved sources](../ref/SOURCES). [Run records](../ref/UPSTREAM).
