# Peer downloads

Local v1 [torrents](glossary.md#torrent) use HTTP seeds, then HTTP/HTTPS/UDP trackers and outgoing TCP peers. Trackers return compact endpoints or host, port and peer ID lists. Each connection [pipelines](pipeline.md) up to eight 16 KiB blocks. Checked pieces survive peer failure; partial pieces are discarded. Existing output is preserved. Binary data stays in private files.

Checks span files and use two partial seeders:

```sh
dash test/tracker-response.sh
dash test/peer-download.sh
for mode in wrong-hash wrong-index corrupt; do
    dash test/peer-download.sh "$mode"
done
dash test/peer-interop.sh
```

Installed aria2 supplies an independent seeder, when present.

[Four peers](peer-pool.md) can transfer distinct pieces at once. [TCP/HTTP resume](resume.md) works across runs; v2 payloads and browser peers remain unfinished. [PEX](pex.md) and [DHT](dht.md) supply more peers. [Seed](../man/seed.md) · [Magnets](../man/sources.md) · [Trackers](trackers.md) · [Sources](../ref/SOURCES).
