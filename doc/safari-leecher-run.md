# Run the reverse transfer

After local [WebRTC](glossary.md#webrtc)/mDNS approval, create `LOCAL-RTC-APPROVED`. Run `dash ./run-case v4-dash`; open `page.html` in Safari. Call `WT.authorizeLocal()`, then `WT.start()` with the root `magnet` string. Save `WT.offer()` atomically to `v4-dash/tracker/offer.json`. At `answer-ready`, pass private `answer.json` to `WT.accept()` promptly.

Keep Safari active and poll `WT.summary()` and `WT.stats()` through transfer and drain. Long gaps coincided with consent expiry. Save the verified, really closed summary as `v4-dash/browser-proof.json`; signaling has secrets. Keep the PC alive until `native-complete`, then call `WT.finish()`. The harness requires exact uploads and stopped before Close1000. Repeat `v6-system` with a fresh page.

The observer holds reaping only after seed attachment, copies status before checks, and releases its lock on all exits. It requires native owner0/CLOSED/drained, slot deletion and actor retirement; it changes no packets or gather.
