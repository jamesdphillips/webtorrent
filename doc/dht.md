# DHT discovery

The CLI uses [DHT](glossary.md#dht) for v1/v2 peer discovery and hash-only magnets. HTTP seeds and tracker peers are tried first. Seeding announces after data verification and TCP binding. Private torrents exclude DHT and direct peer hints.

Saved [BEP 5, 27, and 32](../ref/SOURCES) define messages, private policy, and separate IPv4/IPv6 tables. Replies match source, transaction, and verified node ID. Eight good contacts fit each bucket; own buckets split. Stale contacts get probes and bucket ranges refresh. Lookups allow three requests per family. Peer storage holds 1024 entries; replies stay within 1024 bytes. Unsorted dictionaries are accepted only for DHT; repeated keys fail.

[Worker](dht-worker.md) · [Caller contract](dht-state.md) · [User settings](../man/sources.md).

Run `dash test/dht-cli.sh` for real seed announcements, nodes, IPv4/IPv6 magnets, metadata, payloads, PORT probes, cache reuse, private exclusion, and shutdown. [Independent check](../test/dht-interop.sh).
