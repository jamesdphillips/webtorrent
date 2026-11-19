set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/native/datagram.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-datagram-deadline.XXXXXXXX")
udp_pid=;udp_reader=
trap 'udp_close;rm -rf "$work"' 0
trap 'exit 143' INT HUP TERM
udp_binary=$work/udp
udp_open "$work/socket" 0
port=$(od -An -j2 -N2 -tu1 "$udp_dir/local" | awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n}')
"$udp_binary" resolve ::1 "$port" > "$work/to"
printf '\000\377\012\015' > "$work/payload"
# Leave an expired timer notification unread, then request a fresh deadline.
udp_timeout 0
udp_read 4 "$work/expired"
cat "$work/expired" > "$udp_dir/out"
udp_timeout 1000
udp_send "$work/to" "$work/payload"
deadline_rc=0;udp_receive || deadline_rc=$?
if [ "$deadline_rc" -ne 0 ];then printf 'FAIL: stale UDP timeout hid the queued datagram (%s)\n' "$deadline_rc";exit 1;fi
cmp "$work/payload" "$udp_dir/body"
udp_timeout 25
deadline_rc=0;udp_receive || deadline_rc=$?
[ "$deadline_rc" -eq 2 ]
udp_generation=2147483646
udp_timeout 0
udp_read 4 "$work/expired"
cat "$work/expired" > "$udp_dir/out"
udp_timeout 0
[ "$udp_generation" -eq 1 ]
deadline_rc=0;udp_receive || deadline_rc=$?
[ "$deadline_rc" -eq 2 ]
printf '\000\000\000\000\000\000\000\000' >&7
deadline_rc=0;udp_receive || deadline_rc=$?
[ "$deadline_rc" -eq 2 ]
printf 'PASS: stale UDP timer records are ignored, current deadlines expire, and generations wrap\n'
