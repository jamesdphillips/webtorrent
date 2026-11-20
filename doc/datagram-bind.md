# Bind a UDP socket

The [UDP](glossary.md#udp) helper accepts `bind` and reads one 28-byte address record from stdin before its usual framed traffic. Use `resolve HOST PORT` to produce that record; port zero lets the OS choose a free port. The first output frame reports the bound address and actual port. IPv4 and IPv6 retain their exact local address.

Library callers can use `udp_open DIR 0 ADDRESS_FILE`; the file supplies both address and port. The existing `udp_open DIR PORT` keeps its wildcard socket. Close it with `udp_close` before opening another socket in that shell.

`dash test/datagram-bind.sh` checks two-way binary and empty traffic, sender addresses, occupied ports and malformed records. This supports future [ICE](glossary.md#ice) host candidates; it does not gather them or complete browser transfers.
