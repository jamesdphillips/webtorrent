set -eu
. "$LIB_DIR/ice/hosts.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/browser-local.sh"
. "$ICE_ROOT/browser-turn-stop.sh"
. "$ICE_ROOT/browser-resolve.sh"
root=$1;owner=$2;udp_binary=$3;peer_shell=${ICE_PEER_SHELL-dash};jobs= guard= resolver=
clean(){
    trap '' INT HUP TERM
    for base in "$root"/base[0-9]*;do [ ! -d "$base" ] || : >"$base/stop";done
    browser_turn_stop
    stop_children "$resolver" "$guard" $jobs
}
trap clean 0
trap 'exit 143' INT HUP TERM
printf '%s\n' "$$" >"$root/manager-pid"
watch_parent "$owner" "$$" &guard=$!
browser_local_open
printf '%s %s\n' "$own_ufrag" "$own_password" >"$root/credentials"
: >"$root/ready"
while [ ! -f "$root/stop" ];do
    for child in $jobs;do kill -0 "$child" || exit 1;done
    if [ -f "$root/remote-plan" ] && [ ! -f "$root/remote-ready" ];then browser_resolve_plan;fi
    sleep .025
done
