register(){
 side=$1;logical=$2;remote=$3;tcp=$4;remote_tcp=$5;source=$6
 rpc "$side" local 1 1 "$logical" "$logical" 2000 tcpL host "$tcp";check "$event" CANDIDATE 'TCP local candidate'
 rpc "$side" remote 1 1 "$remote" "$remote" 2000 tcpR host "$remote_tcp";check "$event" CANDIDATE 'TCP remote candidate'
 rpc "$side" local 1 1 "$source" "$source" 1000 udpL host;check "$event" CANDIDATE 'colliding UDP local candidate'
 udp_peer=$b_source;[ "$side" != b ]||udp_peer=$a_source
 rpc "$side" remote 1 1 "$udp_peer" "$udp_peer" 1000 udpR host;check "$event" CANDIDATE 'colliding UDP remote candidate'
 rpc "$side" start 100;check "$event" FORMED 'mixed checklist'
}
open_sockets(){
 rpc a tcp-open "$a_serial" "$a_tcp" "$a_logical" "$b_source";check "$event" TCP-OPEN 'active ownership'
 rpc a tcp-ready "$a_serial" "$a_source";check "$event" TCP-READY 'active physical endpoint'
 rpc b tcp-open "$b_serial" "$b_tcp" "$b_logical" "$a_source";check "$event" TCP-OPEN 'passive ownership'
 rpc b tcp-ready "$b_serial" "$b_source";check "$event" TCP-READY 'passive physical endpoint'
 if [ "${TCP_AGENT_NATIVE-no}" = yes ];then tcp_agent_preconsent;fi
}
start_consent(){
 for side in a b;do
  rpc "$side" consent-start "$1" 4000;check "$event $token" 'TCP-CONSENT active' 'connection-bound consent'
 done
 if [ "${TCP_AGENT_NATIVE-no}" = yes ];then tcp_agent_payload;fi
}
