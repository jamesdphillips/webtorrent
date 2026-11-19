# Discover peers through other peers

Public v1 [torrent](../doc/glossary.md#torrent) downloads automatically accept [PEX](../doc/glossary.md#pex) contacts from connected peers. If initial tracker or explicit peers cannot supply metadata or data, these contacts are tried before DHT. IPv4 and IPv6 work. No extra option or engine is needed.

Known private torrents exclude PEX. Received contacts still need a matching torrent handshake and checked data. With a hash-only magnet, private policy becomes known after metadata verification.

Downloads use one peer at a time; seeds serve peers concurrently. Live-contact forwarding remains pending. [Sources](sources.md) · [Checks and bounds](../doc/pex.md).
