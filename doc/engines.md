# Engine choice

The chosen route is a small [DTLS](glossary.md#dtls) pipe using OS libraries, with protocol logic in shell/awk. It is not yet a [WebRTC](glossary.md#webrtc) data channel or torrent engine. See [progress](transport.md).

Prior options remain explicit legacy choices only:

| Option | WebRTC | Added cost |
| --- | --- | --- |
| [Anacrolix](../ref/anacrolix/README.md) | Yes | About 24 MB binary here; Go and source modules to build. |
| [libtorrent](../ref/libtorrent/upgrade_to_2.1.rst) | Yes | C++ stack, Boost, TLS, libdatachannel; C binding absent from the installed package. |
| aria2 | No | Native downloader and its shared libraries. |

Neither a Go engine nor libtorrent is a default dependency of the new transport. No further installs without user approval. The former Go installer is removed. [Build only](setup.md).
