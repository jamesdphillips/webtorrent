set -eu
root=$1;child=
. "$LIB_DIR/core/children.sh"
. "$PROJECT_TEST_ROOT/listen-port.sh"
trap 'stop_children "$child"' 0
trap 'exit 143' HUP INT TERM
test_listen_port "$$" "$root/port"
"$root/clock" accept "$peer_shell" "$PROJECT_TEST_ROOT/ws-stop-handler.sh" "$root" &child=$!
result=0;wait "$child"||result=$?;child=
printf '%s\n' "$result" >"$root/handler.status"
[ "$result" = 0 ]||exit "$result"
if [ "$WS_STOP_MODE" = late ]||[ "$WS_STOP_MODE" = late-update ];then
 WS_STOP_STAGE=reconnect "$root/clock" accept "$peer_shell" "$PROJECT_TEST_ROOT/ws-stop-handler.sh" "$root" &child=$!
 result=0;wait "$child"||result=$?;child=
 printf '%s\n' "$result" >"$root/reconnect-handler.status"
fi
exit "$result"
