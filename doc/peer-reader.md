# Peer reader descriptors

Asynchronous peer reads use descriptor 4 as input. After duplicating it to standard input, the read child closes the unused descriptor 3 send writer and redundant descriptor 4 alias.

A pending reader can outlive caller cancellation around process launch. Keeping the send writer open prevents transport EOF and can stall shutdown after payload verification. Closing the unused descriptors removes that blocker without changing protocol or timeout rules.

`dash test/peer-reader-fds.sh` holds a reader pending and verifies send EOF plus exact binary input. It fails before the fix and passes in both shells after it. [Native download and shutdown proof](../ref/os-transport/peer-reader-eof-proof.json) records both graceful phases.
