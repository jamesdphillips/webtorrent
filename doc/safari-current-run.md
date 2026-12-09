# Safari signaling

Follow the [approval gate](safari-current.md). Open `page.html` in Safari; confirm `WT.started` is false and `isSecureContext` true. After approval call `WT.authorizeLocal()` and create `LOCAL-RTC-APPROVED` in the fixture directory.

Use `v4-dash`, then a fresh page with `v6-system`; replace CASE below. Call `await WT.start('CASE')`, poll for `offer-ready`, and save `WT.offer` privately as `CASE/offer.sdp`. Start `./run-case CASE` in its own shell session.

Wait for `CASE/answer-ready`; pass that [SDP](glossary.md#sdp) text to `await WT.answer(text)`, then touch `CASE/start`. Poll `WT.snapshot()` regularly; idle Safari runs have expired consent.

The worker forces the IP family over [UDP](glossary.md#udp) with [DTLS](glossary.md#dtls). Public [STUN](glossary.md#stun)/[TURN](glossary.md#turn) servers and native [TCP](glossary.md#tcp) candidates stay off. This does not test [NAT](glossary.md#nat) or tracker discovery. [Payload/reset sequence](safari-current-reset.md).
