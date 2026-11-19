# Resume storage

`lib/resume/store.sh` stores complete v1 [torrent](glossary.md#torrent) pieces by expected hash and length. It checks a private copy before renaming within the destination folder. Reads recheck length and hash before publishing a working copy. Failed validation preserves existing destinations.

Run `dash test/resume-store.sh` for binary snapshots, missing/truncated/corrupt entries, wrong lengths, invalid keys, links, concurrent writers/readers, and temporary-file cleanup. Cache symlinks are rejected on reads; atomic writes replace the link itself. A symlinked cache folder is rejected.

Run `dash test/resume-cli.sh` for TCP progress across processes, missing-only peers, offline cache reads, and damaged-cache rejection. [HTTP resume](resume-http.md) covers provisional files and ranges. [Usage](../man/resume.md) · [Quotas](modules.md) · [Peer scope](peers.md).
