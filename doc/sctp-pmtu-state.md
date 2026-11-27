# PMTU states

The [SCTP](glossary.md#sctp) [state machine](../lib/sctp/pmtu.awk) models [RFC 8899 §5](../ref/os-transport/rfc8899.txt). Budgets are SCTP bytes; the transport must convert IP limits and report the full packet size. [API](sctp-pmtu-api.md).

A size is learned only after a fresh token has both a nonfragmenting packet report and a matching acknowledgment on the current path. Conflicting sizes or a fragmentable copy disable probing and invalidate that token.

The probe timer defaults to 16 seconds and accepts longer transport timeouts through 60 seconds. Three consecutive losses end search or trigger minimum-size fallback. A completed search waits 600 seconds before another increase; SCTP has no separate confirmation timer. Path changes preserve the token counter but discard pending and learned limits.

The [direct UDP runtime](rtc-pmtu.md) uses these states. [DATA-loss triggers](rtc-pmtu-blackhole.md) restart BASE; relay probing remains open. [Checks](../test/sctp-pmtu.sh).
