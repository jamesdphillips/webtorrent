# TCP resume

`lib/resume/store.sh` stores complete v1 [torrent](glossary.md#torrent) pieces by expected hash and length. It checks a private copy before renaming within the destination folder. Reads recheck length and hash before publishing a working copy. Failed validation preserves existing destinations.

Run `dash test/resume-store.sh` for binary snapshots, missing/truncated/corrupt entries, wrong lengths, invalid keys, links, concurrent writers/readers, and temporary-file cleanup. Cache symlinks are rejected on reads; atomic writes replace the link itself. A symlinked cache folder is rejected.

Run `dash test/resume-cli.sh` for TCP progress across processes, a missing-piece-only peer, complete-cache reads without tracker contact, and damaged-cache rejection. [Usage](../man/resume.md). HTTP partial transfers and ranges remain pending. [Quotas](modules.md) · [Peer scope](peers.md).
