# Native helpers

Helpers build on demand with the existing `../shcc-cli/bin/cc` and macOS SDK tools. The [user cache](native-cache.md) reuses builds. No user build command is needed. Only macOS arm64 is supported here; builds fetch no packages and invoke no host C/C++ compiler.

In a Git [worktree](glossary.md#worktree), provide that same sibling compiler path, or a symlink to the existing shcc checkout. No second compiler is needed.

Developer-only bindings live under `script/`: `build-datagram OUTPUT` and `build-transport OUTPUT` copy a cached helper to a chosen path. SDK link stubs are temporary; results import OS libraries only.

The downloader uses shell/awk, curl, nc and OpenSSL. The [WebRTC](glossary.md#webrtc) transport remains a prototype. [Usage](../man/README.md) · [Checks](checks.md)
