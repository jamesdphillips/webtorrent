set -eu
cd "$(dirname "$0")/../.."
. test/ice-tcp/agent-helper.sh
. test/ice-tcp/agent-candidates.sh
if [ "${TCP_AGENT_NATIVE-no}" = yes ];then
 . test/ice-tcp/agent-native.sh
else
 a_source=4:7f000001:4000:0;b_source=4:7f000001:4001:0
 a_logical=4:7f000001:9:0;b_logical=$b_source
fi
a_serial=7;b_serial=11;a_tcp=active;b_tcp=passive
a_password=LLLLLLLLLLLLLLLLLLLLLL;b_password=RRRRRRRRRRRRRRRRRRRRRR
a_role=${TCP_AGENT_ICE_ROLE-controlling};b_role=controlled
case $a_role in controlling) ;;controlled) b_role=controlling;;*) exit 1;;esac
rpc a init 0 "$a_role" 9000000000000000 left "$a_password" rght;check "$event" READY 'active controller'
rpc b init 0 "$b_role" 8000000000000000 rght "$b_password" left;check "$event" READY 'passive controller'
register a "$a_logical" "$b_source" active passive "$a_source"
register b "$b_logical" "$a_logical" passive active "$b_source"
rpc a tcp-open 1 passive "$a_logical" "$b_source";check "$event" INVALID 'unowned TCP role refused'
rpc a tcp-ready 999 "$a_source";check "$event" INVALID 'unknown socket completion refused'
open_sockets
rpc b tcp-request 0 999 passive 00;check "$event" IGNORE 'unowned incoming socket refused'
rpc b tcp-request 0 11 active 00;check "$event" IGNORE 'wrong incoming role refused'
rpc a tcp-lost -1 7;check "$event" INVALID 'stale owner clock refused'
cycle 0
rpc a path-valid 103 "$a_source" "$b_source" "$a_serial";check "$event" VALID 'validated TCP media path'
rpc a path-valid 103 "$a_source" "$b_source" -;check "$event" IGNORE 'TCP proof cannot authorize UDP media'
rpc a path-valid 103 "$a_source" "$b_source" 999;check "$event" IGNORE 'unowned TCP media path'
start_consent 103
nonce_index=$((nonce_index+1));nonce=$(printf '%024x' "$nonce_index")
rpc a consent-send 4103 "$nonce" 4000;check "$event $token" 'TCP-CONSENT SEND' 'TCP consent sender'
read -r ignored ignored message serial <"$root/output";check "$serial" "$a_serial" 'consent destination owner'
request b 4104 "$message" "$b_password";old_response=$reply_hex
response a 4105 "$reply_hex" "$b_password";check "$event $token" 'TCP-CONSENT active' 'TCP consent response'
. test/ice-tcp/agent-reconnect.sh
. test/ice-tcp/agent-restart.sh
if [ "${TCP_AGENT_NATIVE-no}" = yes ];then tcp_agent_native_finish;fi
printf 'PASS: TCP controller events, authenticated mixed checks, reconnect, consent and retained restart (%s checks)\n' "$checks"
