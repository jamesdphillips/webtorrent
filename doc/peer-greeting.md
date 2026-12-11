# Peer greeting writes

`peer_greeting` prepares a [torrent](glossary.md#torrent) peer's complete68-byte greeting in its private work directory, then sends it to the transport. Clients and seeds share it. This avoids separate data-channel messages for each small header write. Preparation failures send no partial greeting.

Run `dash test/peer-greeting.sh`. A forced slow header producer previously exposed a one-byte first write; both shells now receive the exact plain/extended greeting in one chunk. Missing identity files and header errors publish no bytes.

The historical [proof](../ref/os-transport/peer-greeting-proof.json) records earlier timed-uTP and parallel-TCP failures; greeting coalescing alone did not resolve them. The later [full suite](default-suite.md) passes transport regressions. Its separate unexplained startup failure remains in the history.
