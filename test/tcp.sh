set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/native/build-transport.sh"
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/core/frame.sh"
. ./test/listen-port.sh
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-plain-tcp.XXXXXXXX")
server=;client=
clean(){ stop_children "$client" "$server";exec 5<&- 8>&- 9>&-;rm -rf "$work"; }
trap clean 0
trap 'exit 143' INT HUP TERM
build_transport "$work/client"
printf '\377\377\377\377' >"$work/notice"
printf 'A\000\377Z' >"$work/sent"
printf '\377\012\000\015' >"$work/expected"
wait_size() {
    tries=0
    until [ -f "$1" ] && [ "$(wc -c <"$1")" -ge "$2" ];do
        kill -0 "$client";tries=$((tries+1));[ "$tries" -lt 100 ];sleep .05
    done
}
for host in 127.0.0.1 ::1;do
for mode in ordinary bound;do
    dir=$work/$host-$mode;mkdir "$dir" "$dir/rx"
    mkfifo "$dir/server.in" "$dir/client.in" "$dir/client.out"
    exec 9<>"$dir/server.in" 8<>"$dir/client.in"
    nc -l "$host" 0 <"$dir/server.in" >"$dir/server.out" 8>&- 9>&- & server=$!
    test_listen_port "$server" "$dir/port";read -r port <"$dir/port"
    set -- "$host" "$port" tcp dtls_verify dtls_state dtls_receive -
    [ "$mode" != bound ] || set -- "$@" "$host" 0
    "$work/client" "$@" + <"$dir/client.in" >"$dir/client.out" 5>"$dir/metadata" 8>&- 9>&- & client=$!
    exec 5<"$dir/client.out"
    dd bs=1 count=4 <&5 >"$dir/notice" 2>/dev/null
    cmp "$work/notice" "$dir/notice"
    printf '\000\000\000\000' >"$dir/zero"
    cmp "$dir/zero" "$dir/metadata"
    printf '\004\000\000\000' >&8;cat "$work/sent" >&8
    wait_size "$dir/server.out" 4;cmp "$work/sent" "$dir/server.out"
    cat "$work/expected" >&9
    : >"$dir/actual"
    until [ "$(wc -c <"$dir/actual")" -ge 4 ];do
        frame_read "$dir/rx" <&5
        cat "$dir/rx/payload" >>"$dir/actual"
    done
    cmp "$work/expected" "$dir/actual"
    exec 8>&-
    status=0;wait "$client" || status=$?;client=
    case $status in 0|3) ;;*) exit 1;;esac
    exec 5<&- 9>&-
    stop_children "$server";server=
done
done
printf 'PASS: OS plaintext TCP, IPv4/IPv6, bound endpoints, opt-in readiness and exact duplex binary bytes\n'
