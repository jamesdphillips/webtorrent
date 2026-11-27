# Control packet budgets

`channel_mtu()` returns the [SCTP](glossary.md#sctp) byte budget, or 1200 before discovery. [SACK](glossary.md#sack) reports keep the lowest gaps first; unreported data stays stored. Receive-credit updates use the same bound.

[FORWARD TSN](glossary.md#forward-tsn) summaries split at stream boundaries. The highest announced point remains valid after smaller retries, including wrap through zero. Never-announced virtual tails stay protected.

Unknown extensions follow their stop/skip/report bits; stopping still acknowledges earlier DATA. Error quotes retain the original chunk header and clip its value, per the [official clarification](../ref/os-transport/rfc9260-eid8387.html).

Encoded heartbeat and parameter echoes keep their full bytes and may need IP fragmentation.

[Receive checks](../test/rtc-receive-control.awk) · [Sender checks](../test/rtc-sender-forward-budget.awk) · [Delayed ACK checks](../test/sctp-forward-watermark.awk).
