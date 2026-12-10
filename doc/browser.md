# Current Safari checks

Runtime `152411f` and Safari27.2 pass actual CLI [WebRTC](glossary.md#webrtc) transfers both ways: IPv4/dash and IPv6/system shell. The [fresh proof](../ref/os-transport/safari-152411f-proof.json) pins four cases,20129 metadata bytes and40000 checked payload bytes each. Safari checks metadata and piece hashes with WebCrypto when downloading; the CLI verifies the reverse transfer.

Native owners reach0/CLOSED/drained. The seed CLI then stops with143 as expected. Trackers finish stopped/Close1000. Source and static fixture hashes match.

These owned v1 fixtures use regular Safari-MCP requests. No visible, background or unpolled behavior is proved. Public services stay off; [NAT](glossary.md#nat)/[TURN](glossary.md#turn), stock browser libraries and v2 browser peers remain unproved. A fresh full suite is still needed. [Work left](rtc-work.md).
