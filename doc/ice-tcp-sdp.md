# TCP candidate descriptions

The [TCP](glossary.md#tcp) parser preserves active, passive and simultaneous-open roles through [SDP](glossary.md#sdp) parsing, native address resolution and real [ICE](glossary.md#ice) controller registration. Both shells pass 69 new checks and 33 existing SDP cases. Malformed candidates publish no partial settings.

Mixed descriptions prefer UDP; TCP-only descriptions use `TCP/DTLS/SCTP` and `connection:new`. Generated descriptions roundtrip, and restart aliases retain roles. Rules come from saved RFC 6544 and RFC 8841 section 12.2.

The [checkpoint proof](../ref/os-transport/ice-tcp-sdp-proof.json) pins private files and limits. The [integrated transport](ice-tcp-route.md) connects native owners and selected routing. Native gathering advertises active/passive candidates; simultaneous-open reuse is not advertised. Later [association updates](rtc-sdp-identity.md) have native checks.
