# Independent uTP check

```sh
WEBTORRENT_INTEROP=yes dash test/utp-interop.sh
```

Uses the installed macOS Transmission app as a test peer for plain [µTP](glossary.md#utp). Installs nothing; skips unless enabled, or if the app is absent or already running.

The test uses private data folders, backs up app settings, and restores and compares them on exit. Discovery, port mapping, remote control and update checks are disabled. `KEEP_WORK=yes` retains private test files; failures retain them too.

TCP control and IPv4/IPv6 µTP requests verify multi-block metadata. A forced µTP download checks 40,000 binary bytes across file and piece boundaries. Transmission then downloads the same data from our seed while all 16 TCP acceptors remain stopped. This uses the machine's own IPv4 address because Transmission rejects tracker-supplied loopback contacts.

[Pinned setup sources](../ref/SOURCES) · [Stream checks](utp-checks.md)
