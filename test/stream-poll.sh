set -eu
cd "$(dirname "$0")/.."
ICE_ROOT=$PWD/lib/rtc
. "${STREAM_READ_RUNTIME-$ICE_ROOT/turn-stream-send.sh}"
work=$(mktemp -d /private/tmp/webtorrent-stream-poll.XXXXXXXX)
trap 'rm -rf "$work"' 0
stream=$work/stream;udp_dir=$work/received;turn_stream=$stream
mkdir "$stream" "$udp_dir"
printf peer >"$stream/server";: >"$work/clocks"
udp_binary=unused;udp_pid=$$;turn_stream_reader=$$
stream_control=0;stream_data=0;stream_streak=0;checks=0
clock_fail=no
transport_now(){
 printf x >>"$work/clocks"
 [ "$clock_fail" != yes ]||return 1
 clock_calls=$(wc -c <"$work/clocks")
 printf '%s\n' "$((clock_calls*1000))"
}
check(){ checks=$((checks+1));[ "$1" = "$2" ]||{ printf 'FAIL: stream poll %s: %s != %s\n' "$3" "$1" "$2" >&2;exit 1; }; }
poll(){ poll_result=0;turn_stream_read "$1"||poll_result=$?;check "$poll_result" "$2" 'return status'; }
clock_count(){ check "$(wc -c <"$work/clocks"|tr -d ' ')" "$1" 'clock calls'; }
for i in 0 1 2 3 4;do
 printf 'control%s' "$i" >"$stream/control$i.body"
 printf '100\n' >"$stream/control$i.ready"
done
printf data >"$stream/data0.body";printf '200\n' >"$stream/data0.ready"
for i in 0 1 2 3;do poll 0 0;check "$(cat "$udp_dir/body")" "control$i" 'control order';done
poll 0 0;check "$(cat "$udp_dir/body")" data 'data fairness'
poll 0 0;check "$(cat "$udp_dir/body")" control4 'remaining control'
clock_count 0
cmp "$stream/server" "$udp_dir/from"
poll 0 2;clock_count 0
: >"$stream/ended";poll 0 1;clock_count 0;rm "$stream/ended"
: >"$stream/failed";poll 0 1;clock_count 0;rm "$stream/failed"
poll 500 2;clock_count 2
clock_fail=yes;poll 500 1
printf 'wrap\n' >"$stream/control31.body";printf '1\n' >"$stream/control31.ready"
stream_control=31;stream_streak=0;poll 0 0
check "$stream_control" 0 'ring wrap'
printf 'PASS: nonblocking stream polls avoid clock helpers, preserve fairness, EOF, failure, deadlines and ring wrap (%s checks)\n' "$checks"
