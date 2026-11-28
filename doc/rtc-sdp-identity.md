# DTLS identity updates

[SDP](glossary.md#sdp) changes to fingerprints, negotiated roles or existing [TLS](glossary.md#tls) IDs replace [DTLS](glossary.md#dtls), retaining [SCTP](glossary.md#sctp) state. Keys and roles are staged until an answer is accepted.

The private API accepts `SERIAL identity` for new keys/certificate/TLS ID, or `SERIAL tls-id` to keep the certificate. These reuse a selected [TCP](glossary.md#tcp) connection; [UDP](glossary.md#udp) requires fresh [ICE](glossary.md#ice) candidates. Add `-offer` to force ICE restart. An optional numeric port combines SCTP replacement. Changed message limits apply too.

During checks, old DTLS traffic stays on its old path. New records enter DTLS after nomination; readiness gates SCTP work. Ordinary UDP identity changes are rejected.

[Rules](../ref/os-transport/rfc8842.txt) · [State preservation](../ref/os-transport/rfc8841.txt) · [Checks](../test/rtc-sdp-identity.sh) · [CLI transfer](../test/rtc-sdp-identity-download.sh).
