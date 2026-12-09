# Unordered channel prototype

The shared [SCTP](glossary.md#sctp) [receiver](sctp-forward.md) identifies unordered messages by beginning TSN, ignoring stream sequence fields. Delivery can bypass missing TSNs. Freeing payload preserves gap receipt markers; reclaiming buffered gaps removes their indexes.

[DCEP](glossary.md#dcep) setup stays ordered and reliable. User messages begun before acknowledgment keep ordered fragment flags; later messages use the negotiated mode. Unordered messages do not advance ordered stream sequences. The private reactor supports all six OPEN types.

Both-shell checks cover reversed fragments, wrap, duplicates, mixed streams, loss, empty messages and buffer pressure. [Safari IPv4/IPv6 proof](../ref/os-transport/safari-unordered-proof.json) verifies binary, text and empty messages. [Runs](../ref/UPSTREAM).

[Partial reliability](sctp-partial.md) passes Safari loss checks. [Reset](sctp-reset.md) and [actual CLI/browser integration](browser.md) have separate evidence.
