# Local stream close

The CLI must close its data channel before shutting down the [SCTP](glossary.md#sctp) association. Previously, metadata discovery could finish while Safari kept the channel open. [RFC 8831 section 6.7](../ref/os-transport/rfc8831.txt) requires a stream reset to signal channel closure.

After input drains, the adapter requests a negotiated reset once and consumes the CLOSE notice before requesting association shutdown. A peer without reset support, or an early release with no channel, retains the association fallback. Held output still drains before final cleanup.

`dash test/rtc-stream-close.sh` checks both shells, both message formats, local and remote closure, early release, and the fallback. It verifies exact duplex bytes, close ordering, empty queues and child retirement. A reader diagnostic file is optional: Darwin's system shell skips its EXIT trap on a normal background-function return; successful waits and EOF remain mandatory.
