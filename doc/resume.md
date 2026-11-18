# Resume storage proof

`test/resume-store-prototype.sh` stores complete v1 [torrent](glossary.md#torrent) pieces by expected hash and length. It makes a private copy, checks its length and hash, then renames it within the destination folder. Reads repeat those checks before publishing a private working copy. Failed reads preserve existing output; failed writes preserve a good cache entry.

Run `dash test/resume-store.sh` for binary snapshots, missing/truncated/corrupt entries, wrong lengths, invalid keys, links, concurrent writers/readers, and temporary-file cleanup. Cache symlinks are rejected on reads; atomic writes replace the link itself. A symlinked cache folder is rejected.

This is a storage prototype. CLI integration, restart after interrupted TCP/HTTP transfers, and HTTP ranges remain pending. The source quota has 51 bytes free; the requested larger quota awaits the owner's decision. [Peer scope](peers.md) · [Source records](../ref/UPSTREAM).
