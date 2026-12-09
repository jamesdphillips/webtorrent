# Safari download from the CLI seed

This manual fixture checks [WebRTC](glossary.md#webrtc) in the other direction: Safari gets only a hash-only [magnet](glossary.md#magnet), learns two metadata blocks from the actual CLI seed, checks the info and two piece hashes with WebCrypto, verifies40000 bytes, sends HAVE and closes its data channel. No browser library or runtime gather override is used.

Prepare with `dash test/safari-leecher.sh PROJECT`. This snapshots source, emits a page and helpers, and starts no RTC. The shared [snapshot helpers](safari-current.md) also support a full prebuilt tree with its own files. Use one fresh fixture per runtime revision. Start checks source again; end checks both source and static fixture inputs.

This is manual local proof, outside `test/all.sh`. Read the [run steps](safari-leecher-run.md). Local Safari and possible LAN [mDNS](glossary.md#mdns) need operator approval. Public STUN/TURN and NAT remain off and unproved.
