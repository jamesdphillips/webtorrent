# Library modules

Each [module](glossary.md#module) owns one directory. Limits in [the quota policy](../test/module-quotas.sh) apply separately to source and interfaces:

| Module | KiB each | Responsibility |
| --- | ---: | --- |
| cli (`src/`) | 4 | Arguments and help |
| core | 8 | [Bencode](glossary.md#bencode), bytes, processes |
| metainfo | 10 | Torrent and magnet parsing |
| torrent | 8 | Read, download, seed workflows |
| tracker | 10 | HTTP/UDP discovery and announces |
| dht | 20 | Routing, tokens, lookup |
| peer | 12 | TCP frames, metadata, pieces |
| native | 12 | OS calls and shcc builds |
| sctp | 12 | Association and data codecs |
| ice | 6 | STUN and UDP routing |

Budgets sum to 102 KiB per category; actual usage is reported by `dash test/check-project-quotas.sh`. Modules cannot borrow each other's space. Unassigned files fail. Files remain capped at 4 KiB; all authored C stays below 8 KiB. New modules need explicit policy entries.

[Calls](library.md) · [Uses](module-dependencies.md)
