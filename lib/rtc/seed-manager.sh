set -eu
ICE_ROOT=${ICE_ROOT-$LIB_DIR/rtc};export ICE_ROOT
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/seed-sessions.sh"
. "$ICE_ROOT/seed-workers.sh"
root=$1;rtc_seed_owner=$2;rtc_seed_guard=;rtc_seed_sessions=;rtc_seed_workers=;rtc_seed_retired=0
rtc_seed_clean() {
    rtc_seed_result=$?;trap '' INT HUP TERM
    stop_children "$rtc_seed_guard" $rtc_seed_workers $rtc_seed_sessions
    [ ! -d "${rtc_seed_data-}" ] || rtc_seed_publish || :
    printf '%s\n' "$rtc_seed_result" >"$root/rtc-seed.status"
}
trap rtc_seed_clean 0
trap 'exit 143' INT HUP TERM
case $rtc_seed_owner in ''|*[!0-9]*) exit 1;;esac
[ "$rtc_seed_owner" -gt 1 ] && kill -0 "$rtc_seed_owner" || exit 1
watch_parent "$rtc_seed_owner" "$$" &rtc_seed_guard=$!
rtc_seed_prepare
while :;do
    rtc_seed_now=$(transport_now "$root/udp-pipe")
    printf '%s\n' "$rtc_seed_now" >"$rtc_seed_data/now.next";mv "$rtc_seed_data/now.next" "$rtc_seed_data/now"
    rtc_seed_collect;rtc_seed_attach;rtc_seed_publish
    rtc_seed_online=no
    for rtc_seed_session in $rtc_seed_sessions;do
        if kill -0 "$rtc_seed_session" 2>/dev/null;then rtc_seed_online=yes;fi
    done
    [ "$rtc_seed_online" = yes ] || [ -n "$rtc_seed_workers" ] || exit 1
    sleep .05
done
