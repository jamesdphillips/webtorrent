set -eu
root=$1;child=
. "$LIB_DIR/core/children.sh"
. "$SAFARI_LEECHER_ROOT/listen-port.sh"
trap 'stop_children "$child"' 0
trap 'exit 143' HUP INT TERM
test_listen_port "$$" "$root/port"
"$root/clock" accept "$peer_shell" "$SAFARI_LEECHER_ROOT/tracker-handler" "$root" &child=$!
result=0;wait "$child"||result=$?;child=
printf '%s\n' "$result" >"$root/handler.status"
exit "$result"
