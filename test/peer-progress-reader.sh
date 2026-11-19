set -eu
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/peer/wire.sh"
work=$1;peer_clock=$work/clock;peer_poll=yes;read_child=
trap 'stop_children "$read_child"' 0
trap 'exit 143' INT HUP TERM
trap ':' USR1
pex_flush() { cat "$peer_clock" > "$work/polled"; }
exec 4<"$work/input"
: > "$work/ready"
peer_read 4 "$work/bytes"
