# Default suite checkpoint

The uninterrupted suite on `a0888c8` exits zero, including all trailing cases. All 830 recorded inputs match before and after the run. Installed Transmission checks are explicitly skipped. [Record](../ref/os-transport/tcp-integration-suite-proof.json) · [Raw log](../ref/os-transport/tcp-integration-suite.log) · [Inputs](../ref/os-transport/tcp-integration-files.sha256).

This covers native torrent transfers and discovery, [WebRTC](glossary.md#webrtc) relay transfers, [SCTP](glossary.md#sctp) regressions and [TCP integration](ice-tcp-route.md), including both-shell mixed-carrier restarts, IPv6 restart and concurrent CLI pairs. No other protocol tests overlapped the run.

Those fixtures use owned loopback and offline data. [Current Safari checks](browser.md) are separate; independent [NAT](glossary.md#nat) and [TURN](glossary.md#turn) checks remain. A fresh full suite is still required. [Profile gaps](sctp-work.md) · [Checks](checks.md).
