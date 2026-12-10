# Remaining data-channel work

[SCTP](glossary.md#sctp) startup, sending, receive/reset, shutdown and [SDP](glossary.md#sdp) updates have native checks. [Fresh Safari checks](browser.md) cover runtime `152411f`, actual CLI metadata and40000-byte payloads both ways, IPv4/dash and IPv6/system shell, with regular RPC. [Reset/reuse](safari-current.md) and [unordered DATA](../ref/os-transport/safari-unordered-wire-proof.json) have separate checks.

Run a fresh [full suite](default-suite.md) after this checkpoint. [Profiles](profiles.md) and prebuilt consumers have focused checks. Run [quotas](../test/check-project-quotas.sh); C remains below8192 bytes.

Local Safari/LAN discovery is approved. Public services stay off. Background Safari, independent [NAT](glossary.md#nat)/[TURN](glossary.md#turn) and stock/v2 browser peers remain unproved. [TLS redirects](turn-tls.md), [peer learning](ice-udp-await.md) and [tracker shutdown](peer-stop.md) have separate regressions.
