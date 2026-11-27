set -eu
. "$LIB_DIR/native/datagram.sh"
. "$ICE_ROOT/tcp-endpoint.sh"
base=$1;host=$2;preference=$3;foundation=$4;owner=$5;udp_binary=$6
guard=
trap 'stop_children "$guard"' 0
trap 'exit 143' HUP INT TERM
mkdir "$base" "$base/host"
printf '%s\n' "$$" >"$base/owner-pid"
"$udp_binary" resolve "$host" "$((preference-10000))" >"$base/host/address"
od -An -v -tu1 "$base/host/address"|awk -f "$ICE_ROOT/endpoint.awk" >"$base/endpoint"
printf 'candidate:%s 1 UDP %s %s %s typ host\n' "$foundation" "$((126*16777216+preference*256+255))" "$host" "$((preference-10000))" >"$base/host/candidate"
watch_parent "$owner" "$$" &guard=$!
: >"$base/ready"
while [ ! -f "$base/stop" ];do sleep .025;done
