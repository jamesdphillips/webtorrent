# Local packet mapping

The native [DTLS](glossary.md#dtls) proxy matches outgoing application records to queued [SCTP](glossary.md#sctp) messages. The reactor saves each ordinal and plaintext length before releasing bytes to the OS. A 64-slot queue bounds storage.

The mapper requires sequential records, one application record per datagram, DTLS 1.2 and one of the two measured AES-GCM suites. It checks the 37-byte expansion and retires the matching queue entry. This relies on [ordered, non-idempotent OS sends](transport-send.md).

Overflow, missing entries, record gaps, unsupported ciphers or a new cipher epoch disable mapping for that association. Ordinary forwarding continues. ICE path changes retain record order. The `wire-map/result` file reports the current ordinal and UDP payload size; control records report ordinal zero.

[Checks](../test/dtls-map.sh) · [Native proof](../ref/os-transport/wire-map-proof.json). [Direct UDP PMTU probes](rtc-pmtu.md) use this binding.
