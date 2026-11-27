# Interleaved sender state

`sctp_isend_init` opts a [SCTP](glossary.md#sctp) sender into I-DATA accounting. The caller must first negotiate interleaving. It supplies 32-bit ordered/unordered message numbers, fragment numbers and immutable retry bytes. `pr_send_start` assigns a transmission number when flow and congestion credit permit. One unfinished message may be processed per stream; different streams may overlap.

Partial reliability uses the existing expiry and retry rules. Each abandoned unfinished message reserves its own terminal marker, including when the slot ring is full. `pr_send_emit` emits I-FORWARD-TSN with separate ordered/unordered skip entries and clips the cumulative point to its packet budget. DATA mode retains 16-bit sequence numbers and ordinary FORWARD-TSN.

Run `dash test/sctp-isend.sh`. [Saved rules](../ref/os-transport/rfc8260.txt), §§2.2–2.3. Negotiation and receive admission remain. I-DATA stays disabled. [Queue check](rtc-sender.md) · [Receipt/reset check](rtc-receive.md).
