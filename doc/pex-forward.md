# Live PEX forwarding

Public seed workers publish contacts only after a matching handshake and a declared TCP listen port. The address comes from the actual socket through OS lsof and the native address converter. Unspecified, multicast, and scoped/link-local IPv6 addresses are excluded. Private torrents publish no contacts.

Each [PEX](glossary.md#pex) recipient keeps its sent roster. Updates exclude itself and duplicate endpoints, add only live connections, and withdraw disconnected ones. Combined IPv4/IPv6 additions and drops are each bounded to 50. Remote IDs can change or disable sending without resetting the one-minute limit.

A supervised timer wakes blocked reads with USR1; the peer worker remains the sole socket writer. Active frame processing also checks pending updates.

Run `dash test/pex-live.sh` for real IPv4/IPv6 additions, minute-spaced idle withdrawals, changed IDs, and private exclusion. [Codec](../test/pex-update.sh) · [Deadline checks](../test/pex-forward.sh).
