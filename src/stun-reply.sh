set -eu
[ "$#" -eq 4 ] || { printf 'Usage: stun-reply USERNAME PASSWORD PEER_IPV4 PEER_PORT\n' >&2; exit 1; }
case $1 in ''|*[!A-Za-z0-9+/:]*) exit 1 ;; esac
case $2 in ''|*[!A-Za-z0-9+/]*) exit 1 ;; esac
LC_ALL=C
export LC_ALL
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-stun-reply.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
dd bs=1 count=4097 >"$work/packet" 2>/dev/null
[ "$(wc -c < "$work/packet")" -le 4096 ] || exit 1
od -An -v -tu1 "$work/packet" >"$work/bytes"
reply_step() {
    awk -v phase="$1" -v username="$2" -v ip="$3" -v port="$4" \
        -v expected="$work/expected" -v mac_file="$work/mac.bytes" \
        -f "$SRC_DIR/../lib/bytes.awk" -f "$SRC_DIR/../lib/stun.awk" \
        -f "$SRC_DIR/stun-reply.awk" "$work/bytes"
}
reply_step auth "$1" "$3" "$4" >"$work/input"
/usr/bin/openssl dgst -sha1 -hmac "$2" -binary <"$work/input" >"$work/mac"
od -An -v -tu1 "$work/expected" "$work/mac" >"$work/compare"
# Compare every MAC byte; do not stop at the first mismatch.
awk '{ for (i=1; i<=NF; i++) {
    n++; if (n<=20) expected[n]=$i; else different+=($i!=expected[n-20])
} } END { exit !(n==40 && different==0) }' "$work/compare"
reply_step build "$1" "$3" "$4" >"$work/input"
/usr/bin/openssl dgst -sha1 -hmac "$2" -binary <"$work/input" >"$work/mac"
od -An -v -tu1 "$work/mac" >"$work/mac.bytes"
reply_step seal "$1" "$3" "$4"
