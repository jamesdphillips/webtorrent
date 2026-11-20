# Unordered channel prototype

The private [SCTP](glossary.md#sctp) receiver identifies unordered messages by beginning TSN, ignoring stream sequence fields. Delivery can bypass missing TSNs. Freeing payload preserves gap receipt markers; reclaiming buffered gaps removes their indexes.

[DCEP](glossary.md#dcep) setup stays ordered and reliable. User messages begun before acknowledgment keep ordered fragment flags; later messages use the negotiated mode. Unordered messages do not advance ordered stream sequences. The decoder recognizes six OPEN types, but the adapter currently accepts only reliable ordered/unordered modes.

Both-shell checks cover reversed fragments, wrap, duplicates, mixed streams, loss, empty messages and buffer pressure. [Safari IPv4/IPv6 proof](../ref/os-transport/safari-unordered-proof.json) verifies binary, text and empty messages. [Runs](../ref/UPSTREAM).

FORWARD TSN, timed/retry-limited policies, reset and full integration remain open. [Policies](../ref/os-transport/rfc3758.txt).
