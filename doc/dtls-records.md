# Local DTLS record tracking

`dtls_wire_track(state,bytes,length)` inspects locally produced [DTLS](glossary.md#dtls) records using the [RFC 6347](../ref/os-transport/rfc6347.txt) header layout. It returns an application-record ordinal, zero for control-only traffic, or -1 when ordering cannot be proved.

The state tracks cipher epoch, 48-bit record sequence and application-record count. Handshake records may share a datagram. Epoch-zero cookie mirroring and older handshake epochs do not consume application ordinals. Gaps, replay, unsupported layouts and application-record bundling latch failure. Reset only for a new DTLS association, not an ICE path change.

Record order alone does not identify plaintext messages. A caller must establish that mapping and cancel pending [PMTU](glossary.md#path-mtu) confirmation when it becomes ambiguous. This is a tracking prototype, not yet a production probe binding.

[Checks](../test/dtls-wire.sh) · [Live carrier check](rtc-probe-carrier.md).
