# Build setup

Use the existing `../shcc-cli/bin/cc` and macOS SDK tools:

In a Git [worktree](glossary.md#worktree), provide that same sibling compiler path, or a symlink to the existing shcc checkout. No second compiler is needed.

```sh
bin/webtorrent-build-transport /tmp/webtorrent-dtls
```

This builds a [DTLS](glossary.md#dtls) pipe at the requested path. It installs nothing, invokes no host C/C++ compiler, and fetches no packages. SDK link stubs are temporary; the result imports OS libraries only. Only macOS arm64 is supported here.

The result is a transport prototype. The downloader uses shell/awk, curl, nc, and OpenSSL for HTTP seeds and HTTP/UDP tracker discovery. UDP builds its [OS helper](datagram.md) privately with shcc when needed. No engine install is needed. See [usage](../man/README.md).

[Progress](transport.md) · [Checks](checks.md)
