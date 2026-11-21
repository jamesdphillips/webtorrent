set -eu
root=$1;worker=
. "$LIB_DIR/core/children.sh"
. "$PROJECT_TEST_ROOT/listen-port.sh"
close_worker(){
    [ -n "$worker" ] || return 0
    group=$(ps -o pgid= -p "$worker" 2>/dev/null | tr -d ' ')
    if [ "$group" = "$worker" ];then kill -TERM -- "-$worker" 2>/dev/null || :
    else kill "$worker" 2>/dev/null || :;fi
    wait "$worker" 2>/dev/null || :
}
trap close_worker 0
trap 'exit 143' INT HUP TERM
case $RTC_TRACKER_PHASES in 1|2) ;;*) exit 1;;esac
/usr/sbin/lsof -nP -a -p "$$" -iTCP -sTCP:LISTEN -Fn >"$root/listener-sockets"
awk '/^n/{if($0!~/^n(\[::ffff:)?127[.]0[.]0[.]1\]?:[0-9]+$/)bad=1;n++}END{exit !(n==1&&!bad)}' "$root/listener-sockets"
test_listen_port "$$" "$root/port"
for phase in 1 2;do
    [ "$phase" -le "$RTC_TRACKER_PHASES" ] || break
    mkdir "$root/$phase"
    "$root/clock" accept /bin/sh "$TEST_WS_ROOT/metadata-tracker.sh" "$root/$phase" &worker=$!
    status=0;wait "$worker" || status=$?;worker=
    printf '%s\n' "$status" >"$root/$phase/handler.status"
    [ "$status" -eq 0 ] || exit "$status"
done
: >"$root/listener-complete"
