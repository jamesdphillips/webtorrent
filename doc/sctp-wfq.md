# Weighted stream service

The [SCTP](glossary.md#sctp) scheduler accepts one head per stream, at most 64 streams. `sctp_wfq_offer` takes a stream number, 1–65536 payload bytes and a positive 16-bit weight. The earliest weighted finish tag wins; ties use stream number.

[I-DATA](rtc-sender.md) spends service per fragment. Ordinary DATA selects at message boundaries, spends the whole message cost on its first allocated fragment, then keeps its fragments contiguous. Credit and transmission-number allocation must succeed before `sctp_wfq_sent`; retries spend no extra service. Cancellation removes pending service. Idle streams bank no credit; relative tags bound the clock.

Run `dash test/sctp-wfq.sh` and `dash test/rtc-sender.sh`. [Proof](../ref/os-transport/data-wfq-proof.json) covers byte shares, unequal message sizes, late arrivals, credit, retry and abandonment. [Rules](../ref/os-transport/rfc8260.txt), §3.6; [priorities](../ref/os-transport/rfc8831.txt), §6.4.
