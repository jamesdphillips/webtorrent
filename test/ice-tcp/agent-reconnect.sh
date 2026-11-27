if [ "${TCP_AGENT_NATIVE-no}" = yes ];then native_close;fi
for side in a b;do
 serial=$a_serial;[ "$side" != b ]||serial=$b_serial
 rpc "$side" tcp-lost 4200 "$serial";check "$event" TCP-CLOSED 'owner closure'
 rpc "$side" selected 1 1;check "$event" PENDING 'closed path withdrawn'
 rpc "$side" consent-state 4201;check "$event $token" 'TCP-CONSENT closed' 'closed socket has no consent'
done
a_serial=8;b_serial=12
[ "${TCP_AGENT_NEW_SOURCE-no}" != yes ]||a_source=4:7f000001:4002:0
if [ "${TCP_AGENT_NATIVE-no}" = yes ];then tcp_agent_reopen;fi
open_sockets
rpc a consent-start 4202 4000;check "$event" PENDING 'reconnect cannot inherit selection or consent'
cycle 4300
start_consent 4403
hex=$(TCP_PACKET_BYPASS=yes accepted "$b_password" "$old_response")
rpc a tcp-receive 4404 7 "$hex" 8000000000000000;check "$event" IGNORE 'old socket cannot replay consent'
rpc a tcp-lost 4405 7;check "$event" INVALID 'old closure cannot close new owner'
