# Magnet metadata over data channels

`rtc_metadata_resolve` is an internal [WebRTC](glossary.md#webrtc) provider for [magnet](glossary.md#magnet) resolution. The host supplies `metadata_peer_exec` and process helpers. Inputs under `work`: trackers, peer-id, info-sha, optional info-full/magnet-v2. Success returns verified metadata and layers; failure returns nonzero.

Native peers, [PEX](glossary.md#pex) and [DHT](glossary.md#dht) run first. Up to four tracker sessions allow 120 seconds for discovery. A metadata attempt checks peer identity and has a 30-second idle/five-minute total limit. Partial reads refresh idle time. Cancellation retires the worker and releases the stream. Piece downloads share session ownership.

`dash test/rtc-metadata.sh` checks rejection. `dash test/rtc-magnet.sh` checks lookup; `dash test/rtc-magnet-download.sh` verifies 40000 bytes across metadata/piece sessions. Both shells pass on loopback; independent interoperability remains open. [Wire rules](../ref/bittorrent/bep_0009.rst).
