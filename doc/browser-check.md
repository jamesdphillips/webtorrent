# Browser check

1. Evaluate the output of `dash test/browser-client.sh` in Safari. Wait for `wtProbe.ready` and [ICE](glossary.md#ice) gathering to finish.
2. Make a fresh absolute temp dir. Save `wtProbe.pc.localDescription.sdp` there as `offer.sdp`. Resolve a UDP candidate from `wtProbe.candidates` with macOS `dscacheutil`; use its IPv4 address and port.
3. Run `dash test/browser-transport.sh DIR PEER_IPV4 PEER_PORT LOCAL_IPV4`. It writes `answer.sdp`. Apply it to `wtProbe.pc` as an answer; change LF to CRLF if needed. Touch `DIR/start`.
4. Check `wtProbe.dc.readyState` is `open` and `wtProbe.messages` is `[[0,255,10,13]]`. The native probe writes `DIR/verified` only after checking the binary reply and sending its ACK. Touch `DIR/stop`; close the peer connection.

Both waits stop at 60 seconds. No `verified` file means failure. `KEEP_WORK=yes` retains native test files. This probe omits full ICE and torrent discovery. [Current checks](browser.md).

[Loss test](retry.md).

[Fragment test](fragments.md).
