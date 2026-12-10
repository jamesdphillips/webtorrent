# TURN files

`BROWSER_TURN_CONFIG` names a private directory for a [TURN](../doc/glossary.md#turn) relay. Use absolute paths and restrict access, with `umask 077` before creating files.

- `server`: an [endpoint list](ice.md), required.
- `username`, `password`: required [prepared credential files](turn-credentials.md).
- `transport`: optional `udp`, `tcp` or `tls`; default `udp`. These select the connection to the server, not the relayed traffic: the relay carries [UDP](../doc/glossary.md#udp).
- `server-name`: required for `tls`; expected [TLS](../doc/glossary.md#tls) certificate name. [Identity checks](turn-tls.md).
- `relay-family`: optional `4` or `6`; defaults to the local socket family.

The server supplies the authentication realm and challenge. Credentials are used for its long-term authentication; they are not certificate pins. Allocations refresh while active; normal stop requests deletion. [Enable](ice.md).
