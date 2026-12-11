# Remaining data-channel work

[SCTP](glossary.md#sctp) startup, sending, receive/reset, shutdown and [SDP](glossary.md#sdp) updates have native checks. [Current Safari checks](browser.md) cover `38baa57`, CLI metadata/40000-byte payloads both ways, IPv4/dash and IPv6/system shell, with regular browser requests. [Reset/reuse](safari-current.md) and [unordered DATA](../ref/os-transport/safari-unordered-wire-proof.json) have separate historical checks.

The [full suite](default-suite.md) and [packaged consumers](profiles.md) pass. [Quotas](../test/check-project-quotas.sh) bound source/interfaces each to584 KiB and C below8192 bytes.

Local Safari/LAN discovery is approved. Public services stay off. Background/unpolled Safari, independent [NAT](glossary.md#nat)/[TURN](glossary.md#turn), stock/v2 browser peers and explicit-input trusted [TLS redirects](turn-tls.md) remain unverified. The earlier DTLS startup failure is unexplained; [suite history](../ref/os-transport/final-suite-attempts.json) retains it.
