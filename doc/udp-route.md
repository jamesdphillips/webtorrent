# Port sharing

`bin/webtorrent-udp-route in SEND LOCK DTLS USER PASS PEER_IP PEER_PORT` reads framed UDP input. It answers authenticated [STUN](glossary.md#stun) Binding requests through SEND and forwards [DTLS](glossary.md#dtls) to DTLS. `out SEND LOCK` forwards the internal DTLS pipe's frames to SEND. These destinations are FIFOs owned by the parent.

First-byte ranges follow [RFC 7983](../ref/os-transport/rfc7983.txt). Other classes and bad STUN are dropped. Zero, short, and oversized frames stop the router. Both writers share one directory lock for each complete frame; lock waits stop after ten tries. The parent must supervise processes and FIFO lifetimes.

`dash test/udp-route.sh` mixes classes and checks concurrent writers. `dash test/dtls-relay.sh` proves mutual DTLS and binary data through both routers. A [limited Safari exchange](browser.md) passes; role conflicts, path selection, and SCTP reliability remain pending. C and native imports are unchanged.
