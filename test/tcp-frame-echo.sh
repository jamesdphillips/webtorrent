set -eu
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/clock.sh"
root=$1;reader=
trap 'stop_children "$reader"' 0
trap 'exit 143' HUP INT TERM
read -r binary <"$root/binary"
exec 4<&0
"${ICE_PEER_SHELL-dash}" "$ICE_ROOT/turn-stream-reader.sh" "$root/passive" "$$" "$binary" packet tcp-frame.awk \
    <&4 4<&- >"$root/passive-reader.log" 2>&1 &reader=$!
exec 4<&-
limit=$(($(transport_now "$binary")+30000))
# Fixed vector lengths are independent of the decoder under test.
printf '\000\000'
for slot in data0 control0 data1;do
    until [ -f "$root/passive/$slot.ready" ];do
        [ ! -f "$root/passive/failed" ]&&kill -0 "$reader"
        [ "$(transport_now "$binary")" -lt "$limit" ];sleep .025
    done
    case $slot in data0) printf '\377\377';;control0) printf '\000\024';;data1) printf '\000\001';;esac
    cat "$root/passive/$slot.body"
done
printf '\000\000'
: >"$root/echoed"
until [ -f "$root/release" ];do [ "$(transport_now "$binary")" -lt "$limit" ];sleep .025;done
