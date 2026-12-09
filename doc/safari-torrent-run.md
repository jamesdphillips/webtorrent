# Safari CLI signaling

Start with [preparation and approval](safari-torrent.md). Use CASE `v4-dash` or `v6-system`.

Wait for `CASE/phase1-ready`. Read `CASE/tracker/1/selected.json` and call `WT.accept(1, selected)` in Safari. Poll `WT.summary()` regularly for `answerReady`, then atomically save `JSON.stringify(WT.answer(1))` as `CASE/tracker/1/answer.json` (write a sibling file, then rename).

Require metadata parts 0 and 1. Signal phase 2 on `phase2-ready` without waiting for phase 1's close event. Capture `WT.stats(phase)` when its channel closes. Keep its PC alive until `tracker/PHASE/client-owner.status` is 0, then call `WT.finish(phase)`. Phase 2 must serve 40000 unique bytes and receive both HAVE messages. Keep Safari's original candidates.

Require the wrapper to exit zero, both phase owners/shutdown checks to pass, and `CASE/out/tiny` to match `payload.bin`. Save sanitized browser summaries, endpoint checks, source hash and native statuses. Keep signaling credentials and raw payloads private.
