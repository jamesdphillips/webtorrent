# Native TLS peer names

The internal [TLS](glossary.md#tls) helper supports two stream modes. `tls` verifies the endpoint host. `tls-name` connects to the host/port in arguments 1/2 and verifies the reference identity in argument 7. Arguments 4–6 retain their callback names. The named mode lets a redirect choose an IP while keeping or replacing its certificate identity.

Both modes use OS default trust. Supplying [DTLS](glossary.md#dtls) identity and peer-pin descriptors does not replace TLS trust checks. The name also appears in the TLS server-name extension.

[Test](../test/tls-name.sh) captures a ClientHello on loopback, checks a distinct reference name, and rejects an untrusted certificate despite matching DTLS material. It uses the existing peer selected by `DTLS_OPENSSL`. [OS API](../ref/os-transport/apple-tls-server-name.md) · [Redirect rules](../ref/os-transport/rfc8489.txt) · [Trusted TURN checks](turn-tls.md).
