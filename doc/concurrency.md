# Concurrent seed boundary

The CLI still serves one TCP peer at a time. A fixed pool of OS nc listeners does not solve this on macOS 27.2.1: four processes bind one port, two clients establish connections, but only one listener reads data while three remain idle. IPv4 and IPv6 show the same result.

Run `dash test/nc-shared.sh` to report current behavior and verify shutdown. This is an optional capability probe; a future OS may report two receiving servers. [Raw observation and pinned Apple source](../ref/SOURCES) explain the evidence. In that source, the listening descriptor stays open through the accepted connection's read/write loop. The installed binary's exact revision is unknown.

A [shared native listener](tcp.md) now accepts four held binary streams through one kernel queue. Seeding still needs separate peer state, shared verified data, one tracker/DHT identity, summed upload counts, bounded workers, and supervised shutdown. CLI integration remains pending. [Seed scope](../man/seed.md).
