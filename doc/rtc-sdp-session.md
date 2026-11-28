# Ordinary session updates

[SDP](glossary.md#sdp) offers can change message limits keeping [ICE](glossary.md#ice) credentials and the live [DTLS](glossary.md#dtls)/[SCTP](glossary.md#sctp) association. Socket owners, consent and the nominated path stay active.

The internal signaling API accepts `SERIAL update` in `restart.request`, then the usual `remote-offer` and `remote-answer` inputs. Write inputs atomically. Versions must increase; partial credential changes, changed ICE options/pacing/lite mode and restart answers to ordinary offers are rejected.

Generated descriptions contain one nominated candidate. [TCP](glossary.md#tcp) uses `connection:existing`; controlling offers include `remote-candidates`. Related addresses are redacted as allowed by [RFC 8839 §5.1](../ref/os-transport/rfc8839.txt).

[Evidence](../ref/os-transport/rtc-sdp-update-proof.json) lower and raise limits in both directions over native UDP/TCP, including IPv6. Matching native peers only. [Other gaps](sctp-work.md).
