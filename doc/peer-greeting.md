# Peer greeting writes

`peer_greeting` prepares a [torrent](glossary.md#torrent) peer's complete 68-byte greeting in its private work directory, then sends it to the transport. Clients and seeds share it. This avoids turning each small header write into a separate data-channel message. Preparation failures send no partial greeting.

Run `dash test/peer-greeting.sh`. A forced slow header producer previously exposed a one-byte first write; both shells now receive the exact plain/extended greeting in one chunk. Missing identity files and header errors publish no bytes.

Local magnet and byte-stream checks pass. The [proof](../ref/os-transport/peer-greeting-proof.json) records the full-suite stop in the timed uTP hash fixture, also reproduced on a clean older worktree. Parallel TCP stalls remain under investigation; greeting coalescing alone does not resolve them.
