# Prebuilt profiles

Choose an archive for the features you need:

- `bare`: TCP peers, HTTP seeds/trackers, UDP trackers, magnets, v1/v2 metadata, [peer exchange](pex.md), [resume](resume.md) and concurrent seeding.
- `default`: bare plus [DHT](../doc/glossary.md#dht) and [µTP](transport.md).
- `full`: default plus browser/[WebRTC](../doc/glossary.md#webrtc) transport modules. [ICE server files](ice.md).

Extract the archive into its own directory:

```sh
mkdir DIRECTORY
tar -xf webtorrent-default.tar -C DIRECTORY
DIRECTORY/bin/webtorrent info FILE.torrent
```

Use `bin/webtorrent` from there, or add that `bin/` to PATH. It contains only `webtorrent`. Native helpers are included; a compatible prebuilt needs no compiler or SDK. The helper checks its platform and file hashes before use. [Requirements](../doc/setup.md).

Bare does not use DHT or µTP, and forced `--transport utp` fails there. [Transport](transport.md) · [Seeding](seed.md) · [Sources](sources.md)
