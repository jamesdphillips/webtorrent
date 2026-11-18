# Peer downloads

Local v1 [torrents](glossary.md#torrent) use HTTP seeds, then HTTP/HTTPS/UDP trackers and outgoing TCP peers. Trackers may return compact endpoints or lists of hosts, ports, and peer IDs. Each connection [pipelines](pipeline.md) up to eight 16 KiB blocks. Checked pieces survive peer failure; partial pieces are discarded. Existing output is preserved.

Checks use two partial seeders and pieces spanning files:

```sh
dash test/tracker-response.sh
dash test/peer-download.sh
for mode in wrong-hash wrong-index corrupt; do
    dash test/peer-download.sh "$mode"
done
dash test/peer-interop.sh
```

The last check uses installed aria2 as an independent seeder and skips if absent. Runtime uses OS nc.

Peers are tried in turn. Resume across runs, v2-only metadata, and browser peers are pending. [DHT](dht.md) supplies more peers when trackers fail. Use [seed](../man/seed.md) for uploads and [sources](../man/sources.md) for magnets. [Trackers](trackers.md) · [Sources](../ref/SOURCES).
