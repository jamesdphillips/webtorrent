# Build setup

Use the existing `../shcc-cli/bin/cc` and macOS SDK tools:

```sh
bin/build-transport /tmp/webtorrent-dtls
```

This builds a [DTLS](glossary.md#dtls) pipe at the requested path. It installs nothing, invokes no host C/C++ compiler, and fetches no packages. SDK link stubs are temporary; the result imports OS libraries only. Only macOS arm64 is supported here.

The result is a transport prototype. Torrent downloads are pending. Local file details use shell/awk and the existing OpenSSL command; no engine is needed.

[Progress](transport.md) · [Checks](checks.md)
