# Stream reset prototype

[WebRTC](glossary.md#webrtc) closes channels through [SCTP](glossary.md#sctp) stream reset. [RFC 6525](../ref/os-transport/rfc6525.txt) defines RE-CONFIG; [RFC 5061](../ref/os-transport/rfc5061.txt) defines its startup support parameter.

The private codec checks parameter lengths, legal pairs, unknown actions and padding. Its sender retains one immutable request, blocks affected streams and uses bounded retry backoff. In-progress replies suppress timeout error increments. Completion stays blocked until the caller applies successful reset or handles denial.

Dash and system-shell checks pass 158 assertions, including actual packets, lost controls, wrap and denial. [Run record](../ref/UPSTREAM).

No reactor loads or advertises this yet. Deferred receive processing, duplicate request replies, startup negotiation, close notices, native pairs and Safari close/reuse proof remain open. [Partial reliability](sctp-partial.md) is separate.
