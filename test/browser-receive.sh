set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C
export LC_ALL
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-browser-rx.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
awk '{ for (i=1; i<=NF; i++) {
    if ($i !~ /^[0-9a-f][0-9a-f]$/) exit 1
    value=0
    for (j=1; j<=2; j++) value=value*16+index("0123456789abcdef",substr($i,j,1))-1
    printf "%d ",value
} print "" }' ref/os-transport/safari-fragment-trace.hex >"$work/bytes"
replay() {
    awk -v phase=ack -v reply_bytes="$1" -v ack_after="$2" \
        -v complete_file="$work/complete" -v offset_file="$work/offset" \
        -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/cookie.awk -f lib/sctp/message.awk \
        -f lib/sctp/rx.awk -f lib/sctp/rx-unordered.awk -f lib/sctp/reassemble.awk -f lib/sctp/sack.awk \
        -f lib/core/utf8.awk -f lib/sctp/dcep.awk -f test/browser-sctp.awk "$work/bytes"
}
replay 16384 0 >"$work/sack"
[ "$(cat "$work/complete")" -eq 16384 ]
[ "$(cat "$work/offset")" -eq "$(awk '{n+=NF} END{print n}' "$work/bytes")" ]
[ -s "$work/sack" ]
replay 16384 "$(cat "$work/offset")" >"$work/no-new-data"
[ ! -s "$work/no-new-data" ]
rm "$work/complete"
if replay 16385 0 >"$work/bad"; then exit 1; fi
[ ! -e "$work/complete" ]
printf 'PASS: actual Safari fragments, every binary byte, duplicates, incremental ACK\n'
