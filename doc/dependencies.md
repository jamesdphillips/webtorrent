# Dependency cost

Measured on macOS 27.2.1 arm64, SDK 27.2:

| Part | Cost |
| --- | --- |
| Native pipe | 38,784 bytes; three persistent instances in the browser proof |
| Authored C | 8,131 bytes; OS calls, callbacks, identity, and pipe framing |
| Direct native imports | OS Security, Network, CoreFoundation, libffi, libSystem |
| Keyed digest helper | Existing `/usr/bin/openssl`: LibreSSL 3.3.6, 1,704,416 bytes |
| Build | Existing sibling shcc, xcrun, SDK, assembler, linker |
| Added runtime packages | Zero |

The new shell path uses sh, awk, cat, dd, dirname, mkdir, mkfifo, mktemp, mv, od, pwd, rm, rmdir, sleep, and wc. Builds also use ln; tests use dash and Safari. OS libraries and commands are reused, not bundled.

No JavaScript runtime, Go engine, C++ stack, or package manager runs on the new path. Prior engine costs are [separate](engines.md). [Imports and source records](../ref/UPSTREAM) · [Proof audit](proof.md).
