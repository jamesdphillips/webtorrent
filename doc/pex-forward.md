# Live PEX forwarding

Public workers publish contacts after a matching handshake. Outgoing connections use the dialed port; incoming peers must declare a TCP listen port. The IP comes from the actual socket through OS lsof and native conversion. Unspecified, multicast, and scoped/link-local IPv6 addresses are excluded. Private torrents publish no contacts.

Each [PEX](glossary.md#pex) recipient tracks its sent roster. Updates exclude itself and duplicate endpoints, add live connections, and withdraw disconnected ones. IPv4/IPv6 additions and drops are each bounded to 50. ID changes or disabling support do not reset the one-minute limit.

A supervised timer wakes blocked reads with USR1; one worker owns socket writes. Active frames and idle download workers also check updates.

Run `dash test/pex-live.sh` and `dash test/pex-outgoing.sh` for IPv4/IPv6, real minute-spaced withdrawals, dialed ports, and private exclusion. [Codec](../test/pex-update.sh) · [Deadline checks](../test/pex-forward.sh).
