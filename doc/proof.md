# Transport proof audit

The four transport-proof requirements have evidence:

| Requirement | Evidence |
| --- | --- |
| Prove a small [WebRTC](glossary.md#webrtc) transport | Live Safari channel OPEN/ACK, [lost DATA recovery](retry.md), and [16 KiB reassembly](fragments.md); saved wire traces and browser stats |
| Shell/awk protocols; C below 8 KiB via shcc for OS calls | [Current source costs](dependencies.md); module/size gates pass; builds invoke only the required shcc compiler |
| Reuse OS facilities and measure dependencies | [Measured costs](dependencies.md): 38,512-byte DTLS pipe, four direct OS imports, OS tools |
| Ask before installs; no large default engine | No proof-phase installs; build fetches nothing; `test/engine-default.sh` passes |

These prove limited transport. A later broad run needed uTP shutdown intervention; [records](../ref/UPSTREAM) describe the cleanup repair. General ICE, browser torrent transfers and association work remain: [progress](browser.md).
