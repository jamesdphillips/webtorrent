set -eu
LC_ALL=C;export LC_ALL
cd "$(dirname "$0")/../.."
LIB_DIR=$PWD/lib;ICE_ROOT=${REBIND_RUNTIME-$LIB_DIR/rtc};REBIND_TEST_ROOT=$PWD/test/rtc-rebind;export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/build-datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/core/children.sh"
. ./test/rtc-channel-pair.sh
work=$(mktemp -d /tmp/webtorrent-rtc-rebind.XXXXXXXX)
left=;right=
clean() {
    result=$?;trap '' INT HUP TERM
    stop_children "$left" "$right"
    if [ "$result" -eq 0 ] && [ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
    else printf 'Rebind pair files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' INT HUP TERM
CHANNEL_INTERLEAVING=${1-yes}
case $CHANNEL_INTERLEAVING in yes) expected=1;;no) expected=0;;*) exit 2;;esac
export CHANNEL_INTERLEAVING
expected_reset=1;[ "${CHANNEL_STREAM_RESET-yes}" != no ]||expected_reset=0
build_datagram "$work/clock"
peer_shell=${RTC_METADATA_SHELL-dash};export peer_shell
: >"$work/empty"
awk 'BEGIN{for(i=0;i<4096;i++)printf "%c",i%256}' >"$work/payload"
hex=$(od -An -v -tx1 "$work/payload" | tr -d ' \n')
for side in a b;do
    mkdir "$work/$side"
    printf '0\n' >"$work/$side/offset";printf '0\n' >"$work/$side/request"
    printf '1\n' >"$work/$side/notice"
done
CHANNEL_ASSOC_MODE=active CHANNEL_DTLS_CLIENT=yes "$peer_shell" test/rtc-channel-peer.sh \
    "$work/a" "$work/clock" "$$" >"$work/a.log" 2>&1 &left=$!
CHANNEL_ASSOC_MODE=passive CHANNEL_DTLS_CLIENT=no "$peer_shell" test/rtc-channel-peer.sh \
    "$work/b" "$work/clock" "$$" >"$work/b.log" 2>&1 &right=$!
deadline=$(($(transport_now "$work/clock")+180000))
pair_wait_file "$work/a/actors";pair_wait_file "$work/b/actors"
pair_state a ESTABLISHED;pair_state b ESTABLISHED
. "$REBIND_TEST_ROOT/cases.sh"
