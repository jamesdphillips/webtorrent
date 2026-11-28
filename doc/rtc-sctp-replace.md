# Replacing a closed association

The private [SCTP](glossary.md#sctp) API can reuse its reactor and [DTLS](glossary.md#dtls) transport after graceful shutdown. Accepted data must drain first.

`retire` queues one CLOSE notice per data channel. It can be retried under inbox pressure. Consume all old notices before sending `rebind LOCAL_PORT PEER_PORT PEER_LIMIT`. Rebinding starts a fresh association with new tags, sequence numbers and cookie key. Invalid controls leave the current identity intact.

Notice numbers, DTLS offsets and wire counters continue across SCTP generations. The receiver rejects packets and cookies from the retired association. No new native helper.

[Evidence](../ref/os-transport/sctp-rebind-proof.json) cover changed/reused ports, binary bytes, stale replay, [DATA/I-DATA](glossary.md#message-interleaving), both shells, native [UDP](glossary.md#udp)/[TCP](glossary.md#tcp) and IPv6 TCP. [SDP ports](rtc-sdp-port.md) · [DTLS handoff](rtc-dtls-replace.md) · [Profile work](sctp-work.md).
