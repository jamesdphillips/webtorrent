set -eu
cd "$(dirname "$0")/.."
. test/ice-tcp/agent-helper.sh
. test/ice-tcp/agent-candidates.sh
a_source=4:7f000001:4000:0;b_source=4:7f000001:4001:0
a_logical=4:7f000001:9:0;b_logical=$b_source
a_serial=7;b_serial=11;a_tcp=active;b_tcp=passive
a_password=LLLLLLLLLLLLLLLLLLLLLL;b_password=RRRRRRRRRRRRRRRRRRRRRR
a_role=controlled;b_role=controlling
rpc a init 0 "$a_role" 9000000000000000 left "$a_password" rght;check "$event" READY 'controlled full agent'
rpc b init 0 "$b_role" 8000000000000000 rght "$b_password" left;check "$event" READY 'controlling full peer'
register a "$a_logical" "$b_source" active passive "$a_source"
register b "$b_logical" "$a_logical" passive active "$b_source"
open_sockets;cycle 0;start_consent 103
rpc a restart 200 next AAAAAAAAAAAAAAAAAAAAAA peer 2;check "$event" INVALID 'invalid peer mode'
rpc a status;check "${payload%% *}" controlled 'invalid restart preserves role'
rpc a restart 201 next AAAAAAAAAAAAAAAAAAAAAA peer 1
check "$event $token $payload" 'RESTARTED 2 controlling' 'full peer becoming lite changes role'
role_wire(){
 ice_write_hex "$1" >"$work/role.packet"
 od -An -v -tu1 "$work/role.packet" >"$work/role.bytes"
 awk -v role="$2" -f "$LIB_DIR/core/bytes.awk" -f "$LIB_DIR/ice/stun.awk" -f - "$work/role.bytes" <<'AWK'
{for(i=1;i<=NF;i++)b[++n]=$i}
END{if(!stun_layout(b,n,a))exit 1;exit !(role=="controlled"?a[32809]&&!a[32810]:a[32810]&&!a[32809])}
AWK
}
rpc a consent-send 4200 000000000000000000000001 4000
check "$event $token" 'TCP-CONSENT SEND' 'old selected path remains consented'
read -r ignored ignored wire ignored <"$root/output";role_wire "$wire" controlled
rpc b consent-send 4201 000000000000000000000002 4000
check "$event $token" 'TCP-CONSENT SEND' 'previous peer consent'
read -r ignored ignored wire ignored <"$root/output"
request a 4202 "$wire" "$a_password" tcp-old-request
register a "$a_logical" "$b_source" active passive "$a_source"
send_check a 4300;role_wire "$message" controlling
rpc a generation;check "$event $token $payload" 'GENERATION 2 1 1' 'old consent retained alongside new generation'
printf 'PASS: full-to-lite restart changes new check role, retains old role for consent and authenticated old requests (%s checks)\n' "$checks"
