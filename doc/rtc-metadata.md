# Magnet metadata over data channels

`rtc_metadata_resolve` is an internal [WebRTC](glossary.md#webrtc) provider for [magnet](glossary.md#magnet) resolution. The host supplies `metadata_peer` and process helpers. Inputs under `work`: trackers, peer-id, info-sha, optional info-full/magnet-v2. Success returns verified metadata and fetched layers; failures return nonzero.

Resolution tries native peers, [PEX](glossary.md#pex) and [DHT](glossary.md#dht) first. The provider opens at most four tracker sessions, allows 120 seconds for discovery, checks peer identity and borrows a ready byte stream. Each attempt has a 30-second idle and five-minute total limit, then releases the contact and retires its worker. Piece downloads share the session lifecycle.

`dash test/rtc-metadata.sh` covers binary blocks and rejection. `dash test/rtc-magnet.sh` checks CLI lookup through a loopback tracker/data channel. Independent interoperability remains open. [Wire rules](../ref/bittorrent/bep_0009.rst).
