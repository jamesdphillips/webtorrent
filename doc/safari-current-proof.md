# Safari shutdown evidence

Complete both [reset generations](safari-current-reset.md). Require `app.metrics` fields 1–6, 8–10 and 23–25 to be zero: channels, queues, held bytes, flight and pending resets are empty.

Run `./command CASE shutdown`. Require `channel.stats` field 7 to be CLOSED, `channel.shutdown` to begin `complete`, and `dtls-drained` to appear after the final-output drain interval. Touch `CASE/stop`, then require the native job to exit zero and `owner.status` to be zero.

Record live actor identities and verify retirement with current process metadata. Never signal retained PIDs. `WT.finish()` must close the peer connection; close only the owned tab.

Save sanitized `WT.snapshot()`/`WT.stats()`, selected endpoint family/ports, source hash, metrics and exits. Keep credentials, keys and payload captures private. This covers local browser [UDP](glossary.md#udp); [public paths](rtc-work.md) and browser [TCP](glossary.md#tcp) remain separate.
