. ./lib/ice/packet.sh
. ./lib/ice/check.sh
ice_awk() { ice_check_awk "$@"; }
ice_inspect() {
    od -An -v -tu1 "$1" > "$work/inspect.bytes";shift
    ice_check_awk "$@" -f test/ice-check/inspect.awk "$work/inspect.bytes"
}
ice_reply_packet() {
    od -An -v -tu1 "$1" > "$work/request.bytes";shift
    ice_check_awk "$@" -f test/ice-packet/response.awk "$work/request.bytes" > "$work/unsigned"
    ice_seal "$password" < "$work/unsigned"
}
