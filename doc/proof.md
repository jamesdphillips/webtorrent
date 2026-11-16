# Transport proof audit

The four transport-proof requirements have evidence:

| Requirement | Evidence |
| --- | --- |
| Prove a small [WebRTC](glossary.md#webrtc) transport | Live Safari channel OPEN/ACK, [lost DATA recovery](retry.md), and [16 KiB reassembly](fragments.md); saved wire traces and browser stats |
| Shell/awk protocols; C below 8 KiB via shcc for OS calls | 8,131 C bytes; source/size gates pass; `src/build-transport.sh` invokes only the required shcc compiler |
| Reuse OS facilities and measure dependencies | [Measured costs](dependencies.md): 38,784-byte pipe, five direct OS imports, OS tools |
| Ask before installs; no large default engine | No proof-phase installs; build fetches nothing; `test/engine-default.sh` passes |

All documented [checks](checks.md) pass. The tree is committed. This establishes the requested transport proof. The full download CLI, general ICE, and remaining association work are listed in [progress](browser.md).
