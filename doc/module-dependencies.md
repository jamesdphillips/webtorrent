# Module dependencies

| Module | Uses |
| --- | --- |
| core | OS commands |
| native | core, shcc, SDK |
| metainfo | core |
| merkle | core, OpenSSL |
| tracker | core, native |
| dht | core, native |
| peer | core, pex, DHT hooks |
| pex | core, native |
| torrent | core, metainfo, merkle, tracker, dht, peer, resume, native |
| resume | OS commands, piece verification hook |
| sctp | core |
| utp | core, native |
| ice | core |
| cli | torrent, native, ice entry points |

`LIB_DIR` locates libraries. Torrent workflows own helpers' private state. Peer hooks use the workflow's DHT node and policy. Internal helpers are distinct from documented [entry points](library.md).

Libraries have no imports from `src/` or `bin/`. The [library consumer check](../test/library.sh) runs parsing, HTTP download, and cached reads from a library-only copy at a spaced path. The [quota check](../test/check-project-quotas.sh) counts each internal source/interface file in the shared pool.

[Module budgets](modules.md)
