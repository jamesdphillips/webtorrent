# Peer exchange discovery

[PEX](glossary.md#pex) uses saved [BEP 10/11](../ref/SOURCES). Local extension 2 receives updates; remote IDs are negotiated independently. Zero disables support; partial maps retain the previous ID. Known private torrents neither advertise PEX nor consume contacts.

The decoder checks compact IPv4/IPv6 widths, flags, duplicates, added/dropped overlap, and update bounds: 250 initial additions/drops, then 50. Packets are capped at 32 KiB and state at 256 contacts. Drops remove only the advertising connection's entries. Candidate selection deduplicates IPs, with 16 attempts per source and 64 per metadata/payload phase. Peer handshakes and piece hashes remain mandatory.

Run `dash test/pex.sh` and `dash test/pex-cli.sh`. CLI checks cover payload and metadata discovery, IPv6, withdrawals, IDs, and private policy. Installed aria2 metadata/payload checks also pass.

The CLI still connects one peer at a time. Forwarding live contacts awaits concurrent peer support. [Peer scope](peers.md).
