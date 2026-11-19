# Concurrent seeding

One TCP listener feeds 16 isolated peer workers. Each has its own wire state and shares hard links to one checked payload, metadata, and peer identity. One tracker loop and one [DHT](glossary.md#dht) node serve the seed; private policy still applies.

The controller sums live and retired workers' upload counts. Each read phase has a 120-second deadline. It owns worker process groups and the tracker loop, and stops them when the launcher exits, even if killed. Normal shutdown also stops DHT, sends a stopped announce, and removes temporary data. Forced death can leave temporary data behind.

Run `dash test/seed-concurrent.sh`: two downloads finish while a valid peer stays connected. Checks cover shared identity/data, unchanged bytes after source edits, exact counts, deadlines, shutdown, and port reuse. `SEED_POOL_SHELL=/bin/sh` repeats the check with the system shell.

[OS listener](tcp.md) · [Seed usage](../man/seed.md). Outgoing downloads still use one peer at a time.
