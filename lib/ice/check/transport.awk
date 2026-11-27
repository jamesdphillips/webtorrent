# Empty tcp type denotes UDP; role names are the RFC 6544 tcptype values.
function ice_tcp_type(tcp){return tcp==""||tcp~/^(active|passive|so)$/}
function ice_tcp_opposite(tcp){return tcp=="active"?"passive":tcp=="passive"?"active":tcp}
function ice_tcp_pair(local_tcp,remote_tcp){return ice_tcp_type(local_tcp)&&ice_tcp_type(remote_tcp)&&"x"ice_tcp_opposite(local_tcp)=="x"remote_tcp}
function ice_net_key(key,tcp){return key (tcp!=""?SUBSEP "tcp" SUBSEP tcp:"")}
