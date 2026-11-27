# Shared RTT estimate

`lib/core/rto.awk` supplies `rto_sample STATE RTT FLOOR CEILING GRANULARITY` as an awk function. It updates smoothed [RTT](glossary.md#rtt), variance, and the retry timeout. First variance is half the sample; later variance uses weight 1/4 and smoothed RTT uses 1/8. Callers exclude retransmitted samples.

The SCTP adapter keeps its 1,000 ms floor, 60,000 ms ceiling, and one-tick zero-variance adjustment. Tests also exercise the 500 ms uTP floor. Load the [byte helpers](number-fields.md) and this helper before `lib/sctp/tx.awk`.

Run `dash test/rto.sh`, `dash test/sctp-tx.sh`, and `dash test/sctp-retry.sh`. Checks cover exact weights, bounds, clock granularity, unchanged invalid samples, Karn sampling, and saved retry bytes. [Protocol sources](../ref/SOURCES) · [Retry scope](retry.md).
