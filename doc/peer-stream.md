# Connected peer streams

Internal callers may invoke `peer_fetch_exec` with transport `stream` and a ninth argument: the live stream owner's PID. The worker uses stdin/stdout, runs the normal handshake and piece transfer, and leaves scheduling to the peer pool. The CLI transport choices remain auto/tcp/utp.

The transport controller owns the stream process. Worker cleanup closes its descriptors and stops its own readers and timers; it never signals the borrowed owner. A controller must stop the stream after the worker finishes. Peer identity checks still apply. A stream does not publish a TCP/UDP endpoint through [PEX](glossary.md#pex).

`dash test/peer-stream.sh` checks real pooled piece assignment and binary transfer through two local pipes, wrong identity rejection, invalid owners and owner survival. Repeat with `PEER_STREAM_SHELL=/bin/sh`. This entry point prepares [browser integration](../ref/UPSTREAM); it does not yet enable CLI discovery of browser peers.
