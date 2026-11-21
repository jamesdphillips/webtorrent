set -eu
. "$LIB_DIR/ice/hosts.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/base-consent.sh"
. "$ICE_ROOT/base-writer.sh"
. "$ICE_ROOT/base-input.sh"
. "$ICE_ROOT/base-trace.sh"
base=$1;host=$2;preference=$3;foundation=$4;owner=$5
udp_binary=$6;udp_pid= udp_reader= guard= native_guard= writer= writer_guard=
base_cleanup() {
    trap '' INT HUP TERM
    stop_children "$guard" "$native_guard" "$writer_guard"
    [ -z "$udp_pid" ] || kill -KILL "$udp_pid" 2>/dev/null || :
    stop_children "$writer"
    udp_close
}
trap base_cleanup 0
trap 'exit 143' INT HUP TERM
mkdir "$base" "$base/in" "$base/out"
printf '%s\n' "$$" >"$base/owner-pid"
[ "${ICE_REQUIRE_CONSENT-no}" != yes ] || : > "$base/consent-required"
case ${7-} in
    proxy)
        case $host in 127.0.0.1|::1) ;;*) exit 1;;esac;mkdir "$base/host"
        "$udp_binary" resolve "$host" 0 > "$base/host/address"
        udp_open "$base/host/socket" 0 "$base/host/address"
        od -An -v -tu1 "$udp_dir/local" | awk -f "$ICE_ROOT/endpoint.awk" > "$base/host/endpoint"
        ;;
    '') ice_host_open "$base/host" "$host" 1 "$preference" "$foundation" ;;
    *) exit 1 ;;
esac
captured=0;dropped=0
base_input_open
cp "$base/host/endpoint" "$base/endpoint"
printf '0\n' > "$base/controller-in";printf '0\n' > "$base/controller-out"
(exec 7>&- 8<&-;watch_parent "$owner" "$$") & guard=$!
. "$ICE_ROOT/srflx-gather.sh"
srflx_gather
(base_writer) & writer=$!
exec 7>&-
(exec 8<&-;watch_parent "$writer";[ -f "$base/stop" ] || stop_children "$$" "$udp_pid") & writer_guard=$!
base_native_guard "$$" & native_guard=$!
printf '%s\n' "$udp_pid" "$writer" "$guard" "$native_guard" "$writer_guard" > "$base/actors"
: > "$base/ready"
udp_generation=1
while [ ! -f "$base/stop" ];do
    if udp_receive;then
        first=$(od -An -N1 -tu1 "$udp_dir/body");first=${first:-0}
        if [ "$first" -ge 20 ] && [ "$first" -le 63 ] && [ ! -f "$base/first-dtls-in" ];then cp "$udp_dir/packet" "$base/first-dtls-in";fi
        if [ -f "$base/../../capture" ] && [ "$captured" -lt 16 ];then
            mkdir -p "$base/capture";cp "$udp_dir/packet" "$base/capture/$captured";captured=$((captured+1))
        fi
        base_trace in "$udp_dir/packet" "$udp_received" "$first"
        base_input_queue
    else code=$?;[ "$code" -eq 2 ];fi
done
stop_children "$writer_guard";writer_guard=
wait "$writer";writer=
