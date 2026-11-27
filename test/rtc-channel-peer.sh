set -eu
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/multi-helper.sh"
. "$ICE_ROOT/channel.sh"
. "$ICE_ROOT/channel-app-command.sh"
root=$1;udp_binary=$2;owner=$3;jobs=;channel=;channel_guard=
clean() {
    result=$?;trap '' INT HUP TERM
    [ -z "${channel_crypto-}" ] || kill -KILL "$channel_crypto" 2>/dev/null || :
    [ -z "$channel" ] || kill -KILL "$channel" 2>/dev/null || :
    stop_children "${channel_crypto-}" $jobs
    exec 4>&- 6>&-
    printf '%s\n' "$result" >"$root/owner.status"
}
trap clean 0
trap 'exit 143' INT HUP TERM
mkdir "$root/temp" "$root/commands" "$root/responses"
TMPDIR=$root/temp;export TMPDIR
watch_parent "$owner" "$$" & guard=$!;jobs=$guard
application_request=0
exec 6>>"$root/wire"
: >"$root/app.out"
if [ -n "${RTC_CHANNEL_CLOCK-}" ];then
    [ -f "$RTC_CHANNEL_CLOCK" ]
    transport_now() { cat "$RTC_CHANNEL_CLOCK"; }
fi
channel_open
printf '%s\n' "$channel" "$channel_guard" "$guard" >"$root/actors"
while [ ! -f "$root/stop" ];do
    kill -0 "$channel"
    peer_step_time=$(transport_now "$udp_binary")
    if [ "${RTC_CHANNEL_LIMIT-no}" = yes ]&&[ -s "$root/limit.request" ];then
        read -r requested_limit <"$root/limit.request"
        channel_event peer-limit "$peer_step_time" "$requested_limit"
        [ "$(cat "$root/app.status")" = ACCEPTED ]
        rm "$root/limit.request";: >"$root/limit.applied"
    fi
    channel_tick
    if [ -n "${RTC_CHANNEL_CLOCK-}" ];then
        printf '%s\n' "$peer_step_time" >"$root/clock-seen.next"
        mv "$root/clock-seen.next" "$root/clock-seen"
    fi
    channel_application_step
    sleep .01
done
