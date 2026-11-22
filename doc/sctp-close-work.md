# Stream close investigation

Main `3ce550e` passed the full default suite. The `interleave-receive` draft has passing offline [SCTP](glossary.md#sctp) checks but an unresolved native teardown failure. [Evidence](../ref/os-transport/sctp-serial-share-proof.json).

Original15860 finishes metadata, then uploads 40000 bytes in its piece phase. Live inspection sees an assembled payload and zero channel queues. The client stream has `shutdown` but lacks `input-eof` and `input-drained`. The final output is absent; the fixture times out and cancels the answer owner. This is not a successful download/close result.

Next capture FIFO writer descriptors immediately after contact release, before CLI cleanup deletes the paths. Use `lsof -nP` on the transport's `send` FIFO; reading a FIFO consumes protocol data. Preserve owner/stream status and byte counts before cleanup. Determine whether an inherited writer prevents EOF before changing timeouts or protocol logic.
