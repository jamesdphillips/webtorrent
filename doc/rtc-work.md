# Remaining data-channel work

Edit shipped code under `lib/rtc`. Older prototypes live on `prototype/rtc`.

The runtime has tested [SCTP](glossary.md#sctp) [receipt/reset binding](rtc-receive.md), [queue emission](rtc-sender.md) and [pressure checks](sctp-irx-full.md). [Startup](sctp-capabilities.md) offers I-DATA by default with DATA fallback. [Profile gaps](sctp-work.md) remain.

The [full suite](default-suite.md) passes on `a0888c8`, including [TCP candidates](ice-tcp-route.md), restart transfers and concurrent CLI pairs. Transmission is skipped. Earlier startup failures remain unexplained.

[Duplex restart messages](ice-tcp-route.md) pass native checks. Native [TLS](glossary.md#tls) [redirects](turn-tls.md) pass loopback checks. Independent Safari, [NAT](glossary.md#nat) and [TURN](glossary.md#turn) checks remain; external-traffic approval is pending.

Run the [quota check](../test/check-project-quotas.sh) for current source/interface use. C uses 8191 bytes and must stay below 8192. [Runtime](rtc.md).
