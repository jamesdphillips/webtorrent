# TCP stream boundary

The shared [TCP](glossary.md#tcp) helper `turn_stream_open` accepts optional source host/port arguments after the peer name and parser. The source port defaults to zero; explicit ports must fit 0–65535 and require a host. Existing callers keep their argument layout. Native OS binding already exists, so no C change is needed.

The `tcp-frame.awk` parser handles [RFC 4571](../ref/os-transport/rfc4571.txt) lengths, null frames, split/coalesced input and bounded queues. [ICE](glossary.md#ice) requires interface-bound active connections; see [RFC 6544 §7](../ref/os-transport/rfc6544.txt).

`dash test/ice-tcp-wire.sh` covers eight native IPv4/IPv6 cases across both shells, exact source ports, duplicate-tuple rejection, 65535-byte frames and EOF. Eight TURN/TCP cases preserve existing callers across both relay families.

[Frame writes](ice-tcp-frame.md) have separate wire-vector checks. TCP candidate roles, pairing, reliable checks, nomination and restart routing still need integration.
