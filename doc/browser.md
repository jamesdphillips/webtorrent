# Current Safari checks

Runtime `38baa57` passes actual CLI [WebRTC](glossary.md#webrtc) transfers both ways: IPv4/dash and IPv6/system shell. The [fresh proof](../ref/os-transport/safari-38baa57-proof.json) pins four cases,20129 metadata bytes and40000 checked payload bytes each. Safari checks metadata/piece hashes with [Web Crypto](glossary.md#web-crypto) when downloading; the CLI verifies the reverse transfer.

Native owners reach0/CLOSED and complete stream shutdown. The seed CLI then stops as expected. Trackers finish stopped/Close1000; source and fixture hashes match.

These owned v1 fixtures use regular Safari-MCP requests. Visible, background or unpolled behavior is unproved. Public services stay off; [NAT](glossary.md#nat)/[TURN](glossary.md#turn), stock libraries and v2 browser peers remain unproved. The [native suite](default-suite.md) passes separately. [Work left](rtc-work.md).
