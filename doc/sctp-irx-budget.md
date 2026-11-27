# Interleaved receive budget

The [SCTP](glossary.md#sctp) receipt prototype accepts an explicit byte budget up to 4 MiB, enough for one 64 KiB message on each of 64 streams. Storage is allocated as fragments arrive. Each message is bounded at 64 KiB; an oversized fragment sequence is rejected before receipt or eviction. Delivery, eviction and partial-reliability skips refund both message and association bytes. Ordinary DATA keeps its 64 KiB limit.

Run `dash test/sctp-irx.sh`: two overlapping 64 KiB messages must finish with exact bytes and restored receive credit. Limits and oversized partial messages are checked too.

[Full-budget checks](sctp-irx-full.md) cover tail completion and prefix reclamation with compact fragment strings. [Slot reservations](sctp-irx-slots.md) protect metadata. [Startup](sctp-capabilities.md) negotiates the mode; broader admission coverage remains. [Receipt API](sctp-interleaving.md) · [RFC 8260 §6](../ref/os-transport/rfc8260.txt).
