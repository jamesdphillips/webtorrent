# Engine choice

We need [WebRTC](glossary.md#webrtc) and normal torrent peers.

| Option | WebRTC | Cost |
| --- | --- | --- |
| [Anacrolix torrent](../ref/anacrolix/README.md) | Yes | Existing Go command and shell wrapper. Chosen. |
| [libtorrent 2.1.2](../ref/libtorrent/upgrade_to_2.1.rst) | Yes | C++ adapter, Boost, TLS, libdatachannel. Not built here. |
| aria2 | No | Cannot meet the peer requirement. |

Our v1.61.0 Mac build is about 24 MB and links only OS libraries. Go modules are build dependencies. No custom Go code is added; Go is not needed to run it.

[mmap](glossary.md#mmap) avoids a corrupt-file recovery race in default storage. The database is disabled to keep stdout clean. See [tests](checks.md), [setup](setup.md), and [pinned sources](../ref/SOURCES).
