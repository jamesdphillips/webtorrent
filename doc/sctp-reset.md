# Stream reset prototype

[WebRTC](glossary.md#webrtc) closes channels through [SCTP](glossary.md#sctp) stream reset. [RFC 6525](../ref/os-transport/rfc6525.txt) defines RE-CONFIG; [RFC 5061](../ref/os-transport/rfc5061.txt) defines its startup support parameter.

The private codec checks parameter shapes and padding. Its sender retains immutable requests and blocks affected streams until the caller handles reset or denial. In-progress replies suppress timeout error increments.

Receiver state defers reset across missing data, replays replies and handles crossed requests. The caller must bound held DATA, drain old messages and apply incoming sequence reset before committing success.

Both shells pass 626 assertions with real packets, loss, wrap, collisions and bounded cache reuse. [Runs](../ref/UPSTREAM).

No reactor loads or advertises this. Startup negotiation, DATA holding, close notices, native pairs and Safari close/reuse proof remain open. [Partial reliability](sctp-partial.md).
