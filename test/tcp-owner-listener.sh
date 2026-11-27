set -eu
. "$LIB_DIR/core/children.sh"
root=$1;connection=;guard=
clean(){ trap '' HUP INT TERM;stop_children "$guard" "$connection"; }
trap clean 0
trap 'exit 143' HUP INT TERM
read -r binary <"$root/binary";read -r parent <"$root/parent"
peer_shell=$(command -v "${ICE_PEER_SHELL-dash}")
(watch_parent "$parent" "$$") 3>&- &guard=$!
for round in 1 2;do
 base=$root/b$round;mkdir "$base"
 cp "$root/binary" "$base/binary";cp "$root/parent" "$base/parent"
 "$binary" accept "$peer_shell" "$ICE_ROOT/tcp-passive-owner.sh" "$base" &connection=$!
 printf '%s\n' "$connection" >"$base/process"
 wait "$connection";connection=
done
