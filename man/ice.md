# ICE servers

The full profile uses [STUN](../doc/glossary.md#stun) and [TURN](../doc/glossary.md#turn) for [ICE](../doc/glossary.md#ice). Both are off when these variables are unset or empty. Setting them enables traffic to your chosen servers; there is no default public server.

Use absolute paths:

```sh
BROWSER_STUN_ENDPOINTS=/absolute/stun.endpoints BROWSER_TURN_CONFIG=/absolute/turn webtorrent FILE.torrent
```

STUN and TURN `server` files use up to 16 rows, one endpoint per row, without blank lines or comments:

```text
4:c0000201:3478:0
```

This is documentation data. Each row is `family:address:port:scope`: family 4 or 6; 8 or 32 lowercase hex address digits; decimal port 1–65535; decimal scope 0 for IPv4 or an IPv6 interface index. Decimal fields have no leading zeros. Use numeric endpoints, not URLs or names. All rows are checked; the first matching host family is used.

STUN uses [UDP](../doc/glossary.md#udp); successful mappings get keepalives every 15 seconds. [TURN files](turn.md).
