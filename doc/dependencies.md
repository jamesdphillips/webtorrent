# Dependency cost

Measured on macOS 27.2.1 arm64, SDK 27.2:

| Part | Cost |
| --- | --- |
| Native DTLS pipe | 38,512 bytes |
| Raw UDP helper | 50,944 bytes; only libSystem imported |
| Authored C | 8,180 bytes plus 3,445 header bytes; OS boundaries |
| DTLS imports | OS Security, Network, CoreFoundation, libSystem |
| Keyed digest helper | Existing `/usr/bin/openssl`: LibreSSL 3.3.6, 1,704,416 bytes |
| Build | Existing sibling shcc, xcrun, SDK, assembler, linker |
| Added runtime packages | Zero |

The shell path uses sh, awk, cat, cmp, cp, curl, dd, dirname, grep, mkdir, mkfifo, mktemp, mv, nc, od, pwd, rm, rmdir, sleep, tr, and wc. Builds also use ln; tests use dash, jq, and Safari. OS commands are reused.

No JavaScript runtime, Go engine, C++ stack, or package manager runs on this path. [Engine scope](engines.md) · [Imports and source records](../ref/UPSTREAM) · [Proof audit](proof.md).
