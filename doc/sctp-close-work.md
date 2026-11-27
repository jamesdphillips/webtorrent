# Stream close investigation

The send-writer EOF blocker is fixed on main `2d3746f` and this branch `9f341e0`. Both asynchronous read launches close unused descriptors 3 and 4 after duplicating input. The regression fails before the fix and passes repeatedly in both shells. [Explanation](peer-reader.md).

Main run29821 verifies all 40000 output bytes and graceful metadata/piece transport retirement. Both handlers and both pairs of owners exit zero. [Proof](../ref/os-transport/peer-reader-eof-proof.json).

Earlier run15860 remains a failure record; its original surviving descriptor owner was not captured. The reproduced descriptor leak matches its missing-EOF symptom. Optional `RTC_CLOSE_TRACE=yes` captures descriptor metadata and filtered owner status at release without reading FIFO payload.

Live interleaving now has [startup](sctp-capabilities.md), [sender](rtc-sender.md), [reset](rtc-receive.md) and [pressure](sctp-irx-full.md) checks. Independent-peer validation remains.
