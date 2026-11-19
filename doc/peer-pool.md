# Parallel peer downloads

One scheduler assigns pieces to up to four TCP connections. Each has separate wire state and an eight-request [pipeline](pipeline.md). Availability and existing checked pieces guide assignment; a piece has one owner at a time. Failed workers release assignments for another connected peer.

Workers publish only complete, hash-checked pieces through atomic moves. Resume uses the same checked cache. The caller assembles and verifies all pieces before publishing output. Received [PEX](pex.md) contacts merge for later discovery, up to 256 entries; private policy applies.

Workers start network children only after registration. Each watches the actual launcher PID. Shutdown stops readers, sockets, and watchers; forced launcher death can leave temporary data. The scheduler enforces a 120-second deadline per read phase.

Run `dash test/peer-concurrent.sh`, `dash test/peer-failover.sh`, and `dash test/peer-supervision.sh`. [Scheduler proof](../test/peer-pool.sh) · [Peer scope](peers.md).
