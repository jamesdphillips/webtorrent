# ICE-Lite peers

This full [ICE](glossary.md#ice) agent takes the controlling role when either an offer or answer declares a session-level `a=ice-lite`. It sends authenticated checks and nominates a pair; the lite peer need only reply.

If a controlling full peer becomes lite during restart, new checks switch to controlling. Old-path consent keeps the previous role and credentials until the new path is ready. Other full-peer restarts retain their role unless authenticated conflict resolution changes it.

[Flag checks](../test/ice-lite-sdp.sh) reject duplicate, media-level and malformed flags. [Native proof](../test/ice-lite-native.sh) uses a passive loopback reply fixture. [Restart proof](../test/ice-lite-agent.sh) checks new and retained roles on framed wire messages. These are authored fixtures, not independent browser or [NAT](glossary.md#nat) proof.

Rules: [RFC 8445 §6.1.1](../ref/os-transport/rfc8445.txt), [RFC 8839 §5.3](../ref/os-transport/rfc8839.txt).
