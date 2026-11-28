# Native build cache

`webtorrent` builds [native](dependencies.md) helpers when needed. It reuses verified binaries in `$XDG_CACHE_HOME/webtorrent-cli/native`, or `~/Library/Caches/webtorrent-cli/native` when XDG_CACHE_HOME is unset. A first build needs the sibling shcc checkout and macOS SDK; a valid cache works without the compiler.

Keys include native inputs, OS/SDK identity and compiler contents. Changed inputs rebuild; damaged binaries fail verification and rebuild. Concurrent builds publish complete artifacts atomically. Failed builds preserve existing outputs. Library builders stay quiet.

`script/build-datagram OUTPUT` and `script/build-transport OUTPUT` are developer bindings, outside PATH. They warm the same cache and copy a helper to OUTPUT. User commands require no build step.

`dash test/native-cache.sh` checks cache behavior. [Prebuilts](native-prebuilt.md) · [Setup](setup.md) · [Library calls](library.md)
