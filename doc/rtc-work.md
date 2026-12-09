# Remaining data-channel work

[SCTP](glossary.md#sctp) startup, sending, receive/reset, shutdown and [SDP](glossary.md#sdp) updates have native checks. [Current Safari checks](browser.md) verify actual CLI metadata and payloads in both directions, IPv4/dash and IPv6/system shell. [Reset/reuse](safari-current.md) and [unordered DATA](../ref/os-transport/safari-unordered-wire-proof.json) also pass.

Repeat the [full suite](default-suite.md) for the current tree. [Profiles](profiles.md) and prebuilt consumers have focused checks. Run the [quota check](../test/check-project-quotas.sh); C stays below 8192 bytes.

Local Safari and LAN discovery are approved. Public services remain off. Background Safari reliability and independent [NAT](glossary.md#nat)/[TURN](glossary.md#turn) checks remain. [TLS redirects](turn-tls.md) have approved native loopback checks. [Peer learning](ice-udp-await.md) and [tracker shutdown](peer-stop.md) fixes have separate regressions.
