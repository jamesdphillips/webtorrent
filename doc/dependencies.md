# Dependency cost

Measured on macOS 27.2.1 arm64, SDK 27.2:

| Part | Cost |
| --- | --- |
| Native DTLS/TLS/TCP pipe | 72,816 bytes; includes DTLS listener |
| UDP/TCP helper | 67,808 bytes; only libSystem imported |
| Authored C | 8,191 bytes plus 4,161 header bytes; OS boundaries |
| DTLS imports | OS Security, Network, CoreFoundation, libSystem |
| Keyed digest helper | Existing `/usr/bin/openssl`: LibreSSL 3.3.6, 1,704,416 bytes |
| Peer address lookup | Existing OS lsof: 470,608 bytes |
| Launcher lookup | Existing OS ps: 268,736 bytes; only libSystem imported |
| Build | Existing sibling shcc, xcrun, SDK, assembler, linker |
| Added runtime packages | Zero |

The shell path uses sh, awk, cat, cmp, cp, curl, dd, dirname, grep, ln, lsof, mkdir, mkfifo, mktemp, mv, nc, od, ps, pwd, rm, rmdir, sleep, tr, and wc. Tests use dash, jq, and Safari. OS commands are reused.

No Go engine or JavaScript runtime. [Scope](engines.md) · [Source records](../ref/UPSTREAM).
