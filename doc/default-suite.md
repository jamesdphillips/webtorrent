# Default suite checkpoint

The uninterrupted suite on `38baa57` exits zero, including trailing cases. Complete project/compiler inputs and Git status match before/after; compiler aliases are recorded. [Verdict](../ref/os-transport/final-suite-proof.json) · [Inputs](../ref/os-transport/final-suite-source-before.sha256).

Owned local checks cover torrent discovery/transfers, resume, concurrent seeding, [WebRTC](glossary.md#webrtc), [ICE](glossary.md#ice) and [SCTP](glossary.md#sctp). No independent protocol or compile gates overlapped.

[History](../ref/os-transport/final-suite-attempts.json) preserves four failed runs. The earlier [DTLS](glossary.md#dtls) startup failure remains unexplained. Transmission and explicit-certificate [TURN](glossary.md#turn)/[TLS](glossary.md#tls) checks skip. [Safari](browser.md) and [packages](profiles.md) pass separately. Public [NAT](glossary.md#nat)/[TURN](glossary.md#turn), stock/v2-browser and background/unpolled validation remain. [Checks](checks.md).
