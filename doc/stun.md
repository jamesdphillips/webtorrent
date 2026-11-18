# STUN codec

[STUN](glossary.md#stun) is a part of [ICE](glossary.md#ice), not a full path selector.

Load `lib/core/bytes.awk` before `lib/ice/stun.awk` with `LC_ALL=C`. Bytes use numeric arrays indexed from one. `stun_layout` checks framing and records attribute offsets. `stun_fingerprint` checks CRC. Neither authenticates the sender.

`stun_hmac_input` emits the bytes to authenticate, with the header length adjusted to the end of MESSAGE-INTEGRITY. The caller must verify the keyed digest before using attributes. `stun_mapped` decodes an IPv4/IPv6 mapped address; attributes after integrity are ignored except the final fingerprint.

`dash test/stun.sh` reads all three short-term vectors from [RFC 5769](../ref/os-transport/rfc5769.txt). It checks wire parsing, addresses, CRC, and HMAC input with macOS LibreSSL, plus malformed data and wrong keys. It is not a live ICE or browser test. [Sources](../ref/SOURCES).

[Authenticated reply prototype](stun-reply.md).
