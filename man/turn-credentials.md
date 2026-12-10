# TURN credentials

Supply [TURN](../doc/glossary.md#turn) credentials from a provisioner as byte-exact [UTF-8](../doc/glossary.md#utf-8) values already prepared to [OpaqueString](../doc/glossary.md#opaquestring). This interface does not prepare human input or validate every Unicode profile rule.

Put a nonempty username in `username` and password in `password`, with limits of 508 and 763 bytes. Do not include a trailing newline. No trimming or case folding occurs. The client uses a private admitted copy for later challenges; editing the original files does not change an active session.

Malformed UTF-8 and control characters are rejected. Passing those checks alone does not establish OpaqueString preparation: the provisioner remains responsible for the whole profile.

The server supplies a prepared authentication realm. Invalid UTF-8, controls or a realm above 127 Unicode scalar values is rejected before key derivation or reflection. Credentials are not certificate pins.

[Other files](turn.md).
