set -eu
cd "$(dirname "$0")/.."
project=$PWD;LIB_DIR=$project/lib;ICE_ROOT=$LIB_DIR/rtc;LC_ALL=C;export LIB_DIR ICE_ROOT LC_ALL
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$LIB_DIR/../test/listen-port.sh"
. "$ICE_ROOT/turn-stream.sh"
. "$project/test/tcp-frame-source.sh"
. "$project/test/ice-tcp-runtime.sh"
work=$(mktemp -d /private/tmp/webtorrent-tcp-frame-native.XXXXXXXX)
listener= reserve= udp_pid= udp_reader= turn_stream_reader=
clean(){
    result=$?;trap '' HUP INT TERM;turn_stream_close;stop_children "$listener" "$reserve";exec 9>&-
    if [ "$result" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
    else printf 'TCP frame files: %s\n' "$work" >&2;fi
}
trap clean 0
trap 'exit 143' HUP INT TERM
ice_tcp_runtime "$project/test/tcp-frame-echo.sh" "$project/test/tcp-frame-listener.sh"
host=${TCP_FRAME_HOST-127.0.0.1};case $host in 127.0.0.1|::1) ;;*) exit 1;;esac
binding=${TCP_FRAME_BIND-default};case $binding in default|bound) ;;*) exit 1;;esac
mkdir "$work/passive" "$work/passive/rx"
udp_binary=$work/udp;build_datagram "$udp_binary";printf '%s\n' "$udp_binary" >"$work/binary"
"$udp_binary" resolve "$host" 0 >"$work/bind"
peer_shell=$(command -v "${ICE_PEER_SHELL-dash}")
"$udp_binary" listen bind "$peer_shell" "$ICE_ROOT/tcp-frame-listener.sh" "$work" \
    <"$work/bind" >"$work/listener.out" 2>"$work/listener.log" &listener=$!
test_listen_port "$listener" "$work/port";read -r port <"$work/port"
"$udp_binary" resolve "$host" "$port" >"$work/server.address"
tcp_frame_invalid
set -- "$work/active" "$work/server.address" "$host" "$port" tcp - tcp-frame.awk
if [ "$binding" = bound ];then tcp_frame_reserve;set -- "$@" "$host" "$source_port";fi
turn_stream_open "$@"
tcp_frame_source
awk 'BEGIN{for(i=0;i<65535;i++)printf "%c",(i?i%256:23)}' >"$work/data"
awk 'BEGIN{for(i=0;i<20;i++)printf "%c",i}' >"$work/control"
printf '\027' >"$work/one"
printf '\000\000' >"$work/null.wire"
{ printf '\377\377';cat "$work/data"; } >"$work/data.wire"
{ printf '\000\024';cat "$work/control"; } >"$work/control.wire"
printf '\000\001\027' >"$work/one.wire"
for item in null data control one null;do stream_write "$turn_stream" "$work/$item.wire";done
limit=$(($(transport_now "$udp_binary")+30000))
until [ -f "$turn_stream/data1.ready" ]&&[ -f "$turn_stream/control0.ready" ];do
    [ ! -f "$turn_stream/failed" ]&&kill -0 "$udp_pid"&&kill -0 "$turn_stream_reader"
    [ "$(transport_now "$udp_binary")" -lt "$limit" ];sleep .025
done
for item in control data one;do turn_stream_read 0;cmp "$work/$item" "$udp_dir/body";cmp "$work/server.address" "$udp_dir/from";done
cmp "$work/data" "$work/passive/data0.body";cmp "$work/control" "$work/passive/control0.body";cmp "$work/one" "$work/passive/data1.body"
[ ! -f "$turn_stream/data2.ready" ]&&[ ! -f "$turn_stream/control1.ready" ]
# A requested occupied source port must fail, rather than silently using another port.
(
    udp_pid=;turn_stream_reader=
    code=0;turn_stream_open "$work/busy" "$work/server.address" "$host" "$port" tcp - tcp-frame.awk "$host" "$actual_source"||code=$?
    turn_stream_close;[ "$code" -ne 0 ]
)
: >"$work/release";wait "$listener";listener=
until [ -f "$turn_stream/ended" ];do [ ! -f "$turn_stream/failed" ];[ "$(transport_now "$udp_binary")" -lt "$limit" ];sleep .025;done
exec 7>&-
code=0;wait "$udp_pid"||code=$?;udp_pid=;[ "$code" = 3 ]
wait "$turn_stream_reader";turn_stream_reader=
printf 'PASS: native TCP %s %s, exact source endpoint, 65556 payload/65566 framed bytes each way, null packets and clean EOF\n' "$host" "$binding"
