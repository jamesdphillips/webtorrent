set -eu
. "$LIB_DIR/core/children.sh"
root=$1;connection=
trap 'stop_children "$connection"' 0
trap 'exit 143' HUP INT TERM
read -r binary <"$root/binary"
peer_shell=$(command -v "${ICE_PEER_SHELL-dash}")
"$binary" accept "$peer_shell" "$ICE_ROOT/tcp-frame-echo.sh" "$root" &connection=$!
: >"$root/listening"
wait "$connection";connection=
