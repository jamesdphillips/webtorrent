# Remaining data-channel work

Runtime code lives under `lib/rtc`.

[SCTP](glossary.md#sctp) [startup](sctp-capabilities.md), [sender](rtc-sender.md) and [receive/reset](rtc-receive.md) have native checks. [Safari payload/reset/shutdown](../ref/os-transport/safari-current-reset-proof.json) passes in IPv4/dash and IPv6/system shell; [unordered DATA](../ref/os-transport/safari-unordered-wire-proof.json) also passes. CLI/browser torrent composition remains a separate check.

The last [full suite](default-suite.md) pins `a0888c8`; repeat it for the current tree. The [UDP idle backlog](rtc-base-idle.md) and blocked-writer shutdown are fixed.

Local Safari and LAN discovery are approved for this work. Public services remain off. Independent [NAT](glossary.md#nat) and [TURN](glossary.md#turn) checks remain. [TLS redirects](turn-tls.md) have approved native loopback checks.

[Profiles](profiles.md) and prebuilt checks pass. Run the [quota check](../test/check-project-quotas.sh); C stays below 8192 bytes.
