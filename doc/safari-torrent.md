# Safari torrent seeder

`dash test/safari-torrent.sh [RUNTIME]` prepares a source-pinned manual [WebRTC](glossary.md#webrtc) check without starting sockets. It uses the [snapshot helpers](safari-current.md). `SAFARI_TEST_PROJECT` may supply test helpers when the chosen runtime is a full-profile package; its production files stay unchanged.

Open the printed `page.html` in Safari. Wait for `WT.seedReady`; compare `WT.hashHex` with `info.sha1`. After local traffic approval call `WT.authorizeLocal()` and create `LOCAL-RTC-APPROVED`.

Run `./run-case v4-dash`, then repeat with `v6-system` in a fresh tab. The actual CLI starts from a magnet with an owned local tracker. The independent browser seeder implements [BEP 3/9/10](../ref/SOURCES); it serves two metadata blocks and two checked pieces totaling 40000 bytes.

Public discovery servers stay off. Local name discovery can use the LAN; this does not validate public paths or a stock browser library. [Signaling and evidence](safari-torrent-run.md).
