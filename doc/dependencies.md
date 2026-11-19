# Dependency cost

Measured on macOS 27.2.1 arm64, SDK 27.2:

| Part | Cost |
| --- | --- |
| Native DTLS pipe | 38,512 bytes |
| Raw UDP helper | 50,944 bytes; only libSystem imported |
| Authored C | 7,787 bytes plus 3,445 header bytes; OS boundaries |
| DTLS imports | OS Security, Network, CoreFoundation, libSystem |
| Keyed digest helper | Existing `/usr/bin/openssl`: LibreSSL 3.3.6, 1,704,416 bytes |
| Peer address lookup | Existing OS lsof: 470,608 bytes |
| Build | Existing sibling shcc, xcrun, SDK, assembler, linker |
| Added runtime packages | Zero |

The shell path uses sh, awk, cat, cmp, cp, curl, dd, dirname, grep, lsof, mkdir, mkfifo, mktemp, mv, nc, od, pwd, rm, rmdir, sleep, tr, and wc. Builds also use ln; tests use dash, jq, and Safari. OS commands are reused.

No Go engine or JavaScript runtime. [Scope](engines.md) · [Source records](../ref/UPSTREAM).
