# Current Safari check

This manual [WebRTC](glossary.md#webrtc) check is outside the default suite:

```sh
dash test/safari-current.sh
```

It prints a fresh fixture directory with a source snapshot and `page.html`. Preparation starts no browser, compiler, RTC or network. The page is idle; `run-case` also requires an explicit `LOCAL-RTC-APPROVED` file.

Obtain approval for local Safari traffic and possible LAN [mDNS](glossary.md#mdns) before enabling it. Each fixture needs operator approval; none is stored in the repo. [Public network checks](rtc-work.md) need separate approval.

`source.revision`, `source.dirty` and `source.hash` record the actual inputs. Before and after execution, checks compare the original source, snapshot, browser code and payloads. Regenerate after any source change.

Run IPv4/dash, then IPv6/system shell, in fresh tabs. [Signaling](safari-current-run.md) · [Reset checks](safari-current-reset.md) · [Evidence](safari-current-proof.md).
