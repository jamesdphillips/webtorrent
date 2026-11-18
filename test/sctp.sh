set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
LC_ALL=C
export LC_ALL
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-sctp.XXXXXXXX")
trap 'rm -rf "$work"' 0
trap 'exit 130' INT
trap 'exit 143' TERM HUP
awk -f lib/core/bytes.awk -f lib/sctp/packet.awk -f test/sctp.awk >"$work/frame"
printf '\004\000\000\000\000\377\012\015' >"$work/expected"
cmp "$work/expected" "$work/frame"
printf 'PASS: SCTP CRC vectors, INIT encoding, rejection, and binary DTLS framing\n'
