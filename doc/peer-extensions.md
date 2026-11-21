# Peer extension handshake

When a peer advertises the [extension protocol](../ref/bittorrent/bep_0010.rst), the downloader sends its extension handshake before interest and piece requests. Private torrents send the empty message map `d1:mdee`; public torrents retain their [PEX](glossary.md#pex) map. An empty map does not advertise peer exchange.

The local private-transfer fixture rejects payload requests before that empty map and rejects any other private extension message. `dash test/peer-download.sh private-exchange` checks IPv4/IPv6 peers, binary data and cross-file pieces. `dash test/pex-cli.sh` checks discovery and private contact exclusion.

The Safari WebTorrent 3.0.21 seed stalls without the private handshake and serves both pieces after it. See the [source record](../ref/UPSTREAM) for that local interoperability result and its limits.
