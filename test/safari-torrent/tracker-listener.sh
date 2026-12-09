set -eu
hub=$1;child=
. "$LIB_DIR/core/children.sh"
. "$SAFARI_TORRENT_ROOT/listen-port.sh"
trap 'stop_children "$child"' 0
trap 'exit 143' HUP INT TERM
test_listen_port "$$" "$hub/port"
for phase in 1 2;do
 root=$hub/$phase;mkdir "$root"
 "$hub/clock" accept "$peer_shell" "$SAFARI_TORRENT_ROOT/tracker-handler" "$root" &child=$!
 result=0;wait "$child"||result=$?;child=
 printf '%s\n' "$result" >"$root/handler.status"
 [ "$result" = 0 ]||exit "$result"
done
: >"$hub/complete"
