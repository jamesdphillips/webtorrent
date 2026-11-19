# Module dependencies

| Module | Uses |
| --- | --- |
| core | OS commands |
| native | core, shcc, SDK |
| metainfo | core |
| tracker | core, native |
| dht | core, native |
| peer | core, DHT port/hint hooks |
| torrent | core, metainfo, tracker, dht, peer, resume |
| resume | OS commands, piece verification hook |
| sctp | core |
| ice | core |
| cli | torrent, native, ice entry points |

`LIB_DIR` locates library files; it does not select a CLI implementation. Torrent workflows create the private execution context shared by their helpers. Peer hooks use the workflow's DHT node and policy. These internal helpers are distinct from the documented [entry points](library.md).

Libraries have no imports from `src/` or `bin/`. The [library consumer check](../test/library.sh) runs parsing, HTTP download, and cached reads from a library-only copy at a spaced path. The [quota check](../test/check-project-quotas.sh) counts each internal source/interface file in the shared pool.

[Module budgets](modules.md)
