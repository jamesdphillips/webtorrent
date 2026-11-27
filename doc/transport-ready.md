# Transport readiness

Append `+` to the internal [transport invocation](transport-io.md) to request a readiness notice. It works with and without local bind arguments. Before plaintext payload, the helper writes four `ff` bytes: signed length -1. Zero still marks end/error; positive lengths still frame payload. Calls without `+` keep the existing format.

The notice comes from the OS ready callback. With [DTLS](glossary.md#dtls), the supplied certificate pin must pass first. The [SCTP](glossary.md#sctp) adapter can start its association after this notice, so DTLS setup does not consume its retry budget. The initial OS connection limit is 60 seconds; SCTP timers are unchanged. [Delayed-peer check](../test/dtls-server-delay.sh).

`dash test/dtls-ready.sh` checks the notice before any application write, ordinary/bound modes, binary framing and absence of a notice after pin rejection. [OS metadata](transport-metadata.md) uses fd 5.

[OS send processing](transport-send.md).
