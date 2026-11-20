# Unordered channel prototype

The private [SCTP](glossary.md#sctp) receiver tracks unordered messages by beginning TSN, ignoring their stream sequence field. Complete messages can bypass missing TSNs. Freeing payload preserves gap receipt markers; reclaiming buffered gaps removes their message indexes.

[DCEP](glossary.md#dcep) setup stays ordered and reliable. User messages begun before acknowledgment keep ordered fragment flags; later messages use the negotiated mode. Unordered messages do not advance ordered stream sequences. The decoder recognizes six OPEN types, but the adapter currently accepts only reliable ordered/unordered modes.

Both-shell checks cover reversed fragments, TSN wrap, duplicate receipt, mixed streams, two dropped chunks, duplicate retries, empty messages and buffer pressure. [Run records](../ref/UPSTREAM).

Browser proof, FORWARD TSN, timed/retry-limited policies, stream reset and full integration remain open. [Required policies](../ref/os-transport/rfc3758.txt).
