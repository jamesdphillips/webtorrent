# Independent uTP check

```sh
WEBTORRENT_INTEROP=yes dash test/utp-interop.sh
```

Uses the installed macOS Transmission app as a test peer for plain [µTP](glossary.md#utp). Skips unless enabled, or if the app is absent or already running.

Private folders isolate transfers. The test saves settings, restores all keys and values on exit, and stops relaunches holding its profile locks. Version changes abort the run. Discovery, port mapping, remote control and update checks are disabled. `KEEP_WORK=yes` retains private files; failures retain them too.

TCP control and IPv4/IPv6 µTP requests verify multi-block metadata. A forced µTP download checks 40,000 binary bytes across file and piece boundaries. Transmission then downloads the same data from our seed while all 16 TCP acceptors remain stopped. This uses the machine's own IPv4 address because Transmission rejects tracker-supplied loopback contacts.

[Pinned setup sources](../ref/SOURCES) · [Stream checks](utp-checks.md)
