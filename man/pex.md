# Discover peers through other peers

Public v1 [torrent](../doc/glossary.md#torrent) downloads automatically accept [PEX](../doc/glossary.md#pex) contacts from connected peers. If initial tracker or explicit peers cannot supply metadata or data, these contacts are tried before DHT. IPv4 and IPv6 work. No extra option or engine is needed.

Known private torrents exclude PEX. Received contacts still need a matching torrent handshake and checked data. With a hash-only magnet, private policy becomes known after metadata verification.

Public seeds forward connected peers with declared listen ports. Updates are batched at most once per minute, including withdrawals after disconnects. Addresses come from the live sockets; unconnected suggestions are not relayed. Downloads use up to four peers; forwarding currently uses seed connections. [Sources](sources.md) · [Checks and bounds](../doc/pex.md).
