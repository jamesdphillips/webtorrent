# Live message limits

An [ICE](glossary.md#ice) restart can change the peer [SDP](glossary.md#sdp) message limit while retaining [DTLS](glossary.md#dtls) and [SCTP](glossary.md#sctp) identity. New sends obey the new bound immediately. Already accepted larger messages drain before the answer is published or the new path checks begin.

The stream adapter splits buffered input to fit a lowered bound and grants input credit only after all bytes are accepted. Rejected sends keep their offset for retry.

[Worker checks](../test/rtc-message-limit.sh) cover directional limits and buffered input. [Restart checks](../test/rtc-sdp-restart.sh) cover duplex traffic and oversized-send rejection. [CLI checks](../test/rtc-sdp-restart-download.sh) transfer v2 metadata and 40000 bytes across a lowered limit.

[Evidence](../ref/os-transport/sdp-live-limit-proof.json) uses matching native peers. Same-credential updates, changed ports, new fingerprints and new TLS identities remain unsupported. [Profile work](sctp-work.md).
