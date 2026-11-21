set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
ICE_ROOT=$LIB_DIR/rtc;export LIB_DIR ICE_ROOT
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/ice/packet.sh"
. "$ICE_ROOT/multi-helper.sh"
root=$(mktemp -d /tmp/webtorrent-agent-response.XXXXXXXX)
agent=
trap 'stop_children "$agent";exec 5>&-;printf "Agent response files: %s\n" "$root"' 0
trap 'exit 143' INT HUP TERM
mkfifo "$root/events";exec 5<>"$root/events"
ice_multi_awk -v output="$root/output" -v ready="$root/ready" -v audit="$root/audit" \
    -f "$ICE_ROOT/multi-agent.awk" <"$root/events" 5>&- 2>"$root/error" & agent=$!
password=RRRRRRRRRRRRRRRRRRRRRR
local=4:7f000001:31001:0;remote=4:7f000001:31002:0
ice_event init 781854000 controlled 9000000000000000 left LLLLLLLLLLLLLLLLLLLLLL rght
[ "$event" = READY ]
ice_event local 1 1 "$local" "$local" 2130706431 loop4 host;[ "$event" = CANDIDATE ]
ice_event remote 1 1 "$remote" "$remote" 2113937151 other host;[ "$event" = CANDIDATE ]
ice_event start 100;[ "$event" = FORMED ]
ice_event send 781854000 abcdef0123456789abcdef01;[ "$event" = SEND ]
request=$payload;request_token=$token
ice_event bind 781854000 "$request_token" abcdef0123456789abcdef01;[ "$event" = BOUND ]
ice_check_awk -v request="$request" -f - >"$root/unsigned" <<'AWK'
BEGIN{
    for(i=1;i<=length(request);i+=2)b[(i+1)/2]=ice_hex_byte(request,i)
    n=ice_stun_response(r,b,length(request)/2,0,"7f000001",31001,unknown)
    if(!n)exit 1
    for(i=1;i<=n;i++)printf "%c",r[i]
}
AWK
ice_seal "$password" <"$root/unsigned" >"$root/response"
ice_auth "$password" <"$root/response" >"$root/accepted"
hex=$(ice_hex_file "$root/accepted")
ice_event receive 781854001 "$remote" "$local" "$hex" 8000000000000000
printf '%s %s %s\n' "$event" "$token" "$payload" >"$root/result"
[ "$event $token $payload" = 'STATE Running 1' ]
ice_event receive 781854002 "$remote" "$local" "$hex" 8000000000000000
[ "$event $token $payload" = 'STATE Running 0' ]
printf 'PASS: authenticated STUN response reaches controller transaction and replay is ignored; no sockets\n'
