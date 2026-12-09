# Safari seeding to the CLI

Safari 27.2 seeds the actual CLI through a local tracker and [WebRTC](glossary.md#webrtc). IPv4/dash and IPv6/system-shell cases pass magnet discovery, two metadata blocks totaling 20129 bytes, and two hash-checked pieces totaling 40000 bytes. Native owners finish with channel reset and association shutdown; browser connections and owned actors retire. [Current proof](../ref/os-transport/safari-cli-await-proof.json).

The IPv6 case resolves only IPv4 signaled candidates, then learns an authenticated IPv6 [peer-reflexive candidate](glossary.md#peer-reflexive-candidate). [Guard fix](ice-udp-await.md) · [Observations](../ref/os-transport/safari-await-diagnostic-proof.json).

[Earlier fixed-path probes](../ref/UPSTREAM) bypassed CLI discovery.

Background Safari reliability and public network traversal remain unproved. [CLI seeding](browser-seed.md) · [Remaining work](rtc-work.md).
