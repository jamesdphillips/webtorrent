# TCP request window

[Pipelining](glossary.md#pipelining) follows saved [BEP 3](../ref/SOURCES). A connection keeps at most eight 16 KiB requests pending. Each accepted block frees a slot. Replies may arrive out of order; duplicate blocks do not free slots. Stale replies for checked pieces are ignored. Other replies must match the current piece, a requested block offset, and its exact length.

Validated blocks go to their offsets in a private piece file. Only a matching piece hash permits retention. Peer failure discards partial pieces. At most 256 messages without a new block are allowed.

Run `dash test/pipeline.sh`. Its peer waits for eight requests, checks that no ninth arrives, and reverses replies. The suite also covers duplicate replies across pieces, unsolicited offsets, alignment, index, size, corrupt data, short headers, oversized frames, floods, and the system shell.

`dash test/peer-interop.sh` uses installed aria2 as an independent seeder. Peers are still tried in turn. [Peer scope](peers.md).
