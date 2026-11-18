# Peer downloads

Local v1 [torrents](glossary.md#torrent) use HTTP seeds, then HTTP/HTTPS/UDP trackers and outgoing TCP peers. Trackers may return compact endpoints or lists of hosts, ports, and peer IDs. Each connection requests one block at a time, up to 16 KiB. Checked pieces survive a peer failure; partial pieces are discarded. Existing output is preserved.

Checks use two partial seeders and pieces spanning files:

```sh
dash test/tracker-response.sh
dash test/peer-download.sh
for mode in wrong-hash wrong-index corrupt; do
    dash test/peer-download.sh "$mode"
done
dash test/peer-interop.sh
```

The last check uses an already-installed aria2 only as an independent test seeder; it skips if absent. No install occurs. Runtime uses OS nc, not aria2.

Downloads lack parallel requests, resume across runs, DHT, v2-only metadata, and browser peers. Use [seed](../man/seed.md) for uploads and [sources](../man/sources.md) for magnets. [Trackers](trackers.md) · [Sources](../ref/SOURCES).
