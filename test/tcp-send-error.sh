set -eu
cd "$(dirname "$0")/.."
LC_ALL=C;export LC_ALL
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. ./test/listen-port.sh
work=$(mktemp -d /tmp/webtorrent-send-error.XXXXXXXX)
server= client= producer=
clean(){
    stop_children "$producer" "$client" "$server"
    exec 7>&- 8>&- 9>&-
    rm -rf "$work"
}
trap clean 0
trap 'exit 143' INT HUP TERM
script/build-transport "$work/client"
awk 'BEGIN{for(m=0;m<1024;m++){printf "%c%c%c%c",0,16,0,0;for(i=0;i<4096;i++)printf "%c",0}}' >"$work/frames"
mkfifo "$work/server.in" "$work/server.out" "$work/client.in"
exec 7<>"$work/server.out" 8<>"$work/client.in" 9<>"$work/server.in"
nc -l 127.0.0.1 0 <"$work/server.in" >"$work/server.out" 7>&- 8>&- 9>&- & server=$!
test_listen_port "$server" "$work/port";read -r port <"$work/port"
"$work/client" 127.0.0.1 "$port" tcp dtls_verify dtls_state dtls_receive - + \
    <"$work/client.in" >"$work/actual" 5>&- 7>&- 8>&- 9>&- & client=$!
tries=0
until [ -f "$work/actual" ] && [ "$(wc -c <"$work/actual")" -ge 4 ];do
    tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$client";sleep .05
done
printf '\377\377\377\377' >"$work/notice";cmp "$work/notice" "$work/actual"
cat "$work/frames" >"$work/client.in" 7>&- 8>&- 9>&- & producer=$!
sleep .3
pending=no;kill -0 "$producer" 2>/dev/null && pending=yes
kill "$server";wait "$server" 2>/dev/null || :;server=
tries=0
while kill -0 "$client" 2>/dev/null && [ "$(wc -c <"$work/actual")" -lt 8 ];do
    tries=$((tries+1));[ "$tries" -lt 100 ];sleep .05
done
exec 7>&- 8>&- 9>&-
tries=0
while kill -0 "$client" 2>/dev/null;do tries=$((tries+1));[ "$tries" -lt 100 ];sleep .05;done
code=0;wait "$client" || code=$?;client=
[ "$code" -eq 3 ]
stop_children "$producer";producer=
printf 'PASS: TCP peer reset during framed sends, producer pending=%s, helper status3 without a stuck write wait\n' "$pending"
