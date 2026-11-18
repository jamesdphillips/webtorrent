# Module roots are disjoint. Source and interfaces each receive this quota.
module_quotas='cli src 4096
core lib/core 8192
metainfo lib/metainfo 10240
torrent lib/torrent 8192
tracker lib/tracker 10240
dht lib/dht 20480
peer lib/peer 12288
native lib/native 12288
sctp lib/sctp 12288
ice lib/ice 6144'
