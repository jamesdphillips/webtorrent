# Engine scope

The route is a small [DTLS](glossary.md#dtls) pipe using OS libraries, with protocol logic in shell/awk. A limited [WebRTC](glossary.md#webrtc) binary channel works with Safari; the torrent engine is pending. See [progress](transport.md).

The Go engine adapter and its transfer tests have been removed. Local file details use shell/awk and OpenSSL. Downloads fail with a direct message that they are not implemented.

No alternate engine is selected or installed. The saved libtorrent and aria2 sources are past research, not runtime dependencies. [Build](setup.md) · [Checks](checks.md)
