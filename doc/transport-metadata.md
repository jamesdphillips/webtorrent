# Negotiated transport settings

With `+`, the private [transport helper](transport-ready.md) writes four bytes to optional fd 5 before its ready notice: two native little-endian 16-bit values, [cipher suite](glossary.md#cipher-suite) then protocol version. Close fd 5 when unused. Calls without `+` emit no settings. Rejected handshakes emit none. Only pinned DTLS has settings; other modes report zeros.

[DTLS](glossary.md#dtls) values come from the OS security metadata during peer verification. The [SDK header hashes](../ref/os-transport/sdk-header-hashes.txt) pin the getters and enum definitions. A cipher value is not itself a size limit: record framing, encryption expansion, IP/UDP headers and relay encapsulation still need accounting. The OS maximum-datagram query did not expose DTLS expansion in the [local audit](../ref/os-transport/datagram-limit-audit.json).

`dash test/dtls-ready.sh` checks AES-GCM settings and binary framing. Listener and plain TCP tests check the side channel too.
