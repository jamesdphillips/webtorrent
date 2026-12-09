# WebRTC plaintext ceiling

The WebRTC path caps one [SCTP](glossary.md#sctp) plaintext packet at 2048 bytes before [DTLS](glossary.md#dtls). This bounds complete records, while user messages can span many packets.

Pinned [WebKit sources](../ref/webkit-dtls/inspection.json) show a 2048-byte decrypted-read buffer. Its adapter treats leftover plaintext after an atomic DTLS read as truncation; the transport then fails. The queue's allocation size is not an encrypted-datagram admission cap. The installed Safari binary's exact source revision is unknown.

[Path MTU](glossary.md#path-mtu) discovery still probes within the lower of the network budget and this peer compatibility ceiling. Cipher and IP/UDP overhead remain separate. A large loopback IP MTU cannot raise the plaintext ceiling; 64 KiB messages still use fragmentation.

The source inspection explains the bound, not a browser pass. Current Safari payload/reset and shutdown evidence remains a separate [browser gate](sctp-work.md).
