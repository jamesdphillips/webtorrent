set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-retry.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
base=1000000000000
event() {
    awk -v event="$1" -v now="$((base + $2))" -v state_file="$work/state" \
        -v packet_file="$work/saved.frame" -f lib/core/bytes.awk -f lib/sctp/packet.awk \
        -f lib/core/rto.awk -f lib/sctp/tx.awk -f test/browser-tx.awk "$3"
}
data() {
    awk -v tsn="$1" -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/message.awk -f - <<'AWK'
BEGIN { d[1]=0; d[2]=255; d[3]=10; d[4]=13
    n=sctp_data(p,5000,5000,1,tsn,1,0,53,d,4); dtls_emit(p,n) }
AWK
}
data 1 >"$work/data.frame"
od -An -v -tu1 "$work/data.frame" >"$work/data.bytes"
event track 0 "$work/data.bytes"
cmp "$work/data.frame" "$work/saved.frame"
[ -z "$(event tick 999 /dev/null)" ]
[ "$(event tick 1000 /dev/null)" = retry ]
cmp "$work/data.frame" "$work/saved.frame"
# A SACK may include duplicate TSNs without any gap block.
awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/message.awk -f - >"$work/sack.frame" <<'AWK'
BEGIN { n=sctp_sack(p,5000,5000,16909060,1,8)
    be_put(p,15,20,2); be_put(p,27,1,2); be_put(p,29,1,4)
    sctp_checksum(p,32); dtls_emit(p,32) }
AWK
od -An -v -tu1 "$work/sack.frame" >"$work/sack.bytes"
event sacks 1100 "$work/sack.bytes"
awk '{s[$1]=$2} END {if(s["active"]!=0 || s["ack"]!=1 || s["due"]!=0 || s["window"]!=8 || ("srtt" in s)) exit 1}' "$work/state"
[ -z "$(event tick 1101 /dev/null)" ]
data 2 >"$work/data.frame"
od -An -v -tu1 "$work/data.frame" >"$work/data.bytes"
event track 1200 "$work/data.bytes"
cp "$work/state" "$work/before"
awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f lib/sctp/message.awk -f - >"$work/bad.frame" <<'AWK'
BEGIN { n=sctp_sack(p,5000,5000,16909060,2,8)
    be_put(p,27,1,2); sctp_checksum(p,n); dtls_emit(p,n) }
AWK
od -An -v -tu1 "$work/bad.frame" >"$work/bad.bytes"
if event sacks 1300 "$work/bad.bytes"; then exit 1; fi
cmp "$work/before" "$work/state"
[ -z "$(event tick 3199 /dev/null)" ]
[ "$(event tick 3200 /dev/null)" = retry ]
cmp "$work/data.frame" "$work/saved.frame"
printf 'PASS: saved retry bytes, precise deadlines, SACK duplicates, ACK stop, bad SACK\n'
