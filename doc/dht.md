# DHT engine

The [DHT](glossary.md#dht) engine is a prototype, not yet CLI discovery. Saved [BEP 5 and 32](../ref/SOURCES) define messages and separate IPv4/IPv6 tables. [Caller contract](dht-state.md).

It matches replies to source, transaction, and node ID; learns unverified contacts; keeps eight good contacts per bucket; splits its own bucket; pings stale contacts; and refreshes bucket ranges. Lookup allows three requests per family. Binary fields retain zero bytes. Peer storage is bounded to 1024 entries. Replies stay within 1024 bytes.

Run `dash test/dht-packet.sh`, `dash test/dht-routing.sh`, `dash test/dht-lookup.sh`, and `dash test/dht-datagram.sh`. The last uses real IPv4/IPv6 sockets.

[Independent check](../test/dht-interop.sh) uses installed aria2.

The caller must provide current and previous IP-bound tokens. Tests use fixed tokens. Socket lifecycle, secret rotation, saved routing contacts, torrent node hints, private-torrent exclusion, peer PORT messages, and CLI discovery remain to wire.
