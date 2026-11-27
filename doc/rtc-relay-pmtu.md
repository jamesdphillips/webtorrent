# Relay packet budgets

[TURN](glossary.md#turn) probing needs negotiated [DF support](turn-df.md). UDP relay probes require IPv4 on both hops. TCP/TLS relay probes require matching IP families. Other profiles and paths to a remote relay retain minimum packet budgets without learning sizes: DF control on the final hop is unknown. See [RFC 8656 §§13–15](../ref/os-transport/rfc8656.txt).

UDP reports count ciphertext plus the Send indication, padding, fingerprint and first-hop IP/UDP headers. Stream reports count the relayed UDP packet; TCP segmentation is separate. Mapped DTLS adds 37 bytes. Mapper failure disables search and shrinks new DATA immediately.

`dash test/rtc-pmtu-relay.sh` covers 24 profiles, exact encoding, scoped relay keys and candidate replacement. `dash test/rtc-turn-download.sh` verifies metadata, 40000 bytes, 4212-byte probe reports and deletion. Its shared-code loopback fixture limits offers to one allocation per phase; it proves no independent server or browser interoperability.
