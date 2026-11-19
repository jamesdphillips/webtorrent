set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib
. "$LIB_DIR/core/children.sh"
. "$LIB_DIR/native/build-datagram.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/webtorrent-utp-pool-cancel.XXXXXXXX")
server=;client=
cleanup() {
    stop_children "$client" "$server"
    for owned in "$work"/owned-*;do
        [ -f "$owned" ] || continue
        while IFS= read -r child;do stop_children "$child";done < "$owned"
    done
    exec 9>&-
    rm -rf "$work"
}
trap cleanup 0
trap 'exit 143' INT HUP TERM
build_datagram "$work/udp"
mkfifo "$work/input"
exec 9<>"$work/input"
for signal in TERM KILL;do
    root=$work/$signal;mkdir "$root"
    dash test/utp-pool-server.sh "$root/server" "$work/udp" 9>&- > "$root/out" 2> "$root/server.error" & server=$!
    tries=0
    until [ -f "$root/server/ready" ];do
        tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$server";sleep .1
    done
    port=$(od -An -j2 -N2 -tu1 "$root/server/local" | awk '{for(i=1;i<=NF;i++)n=n*256+$i}END{print n}')
    dash test/utp-stream-peer.sh "$root/client" connect ::1 "$port" "$work/udp" < "$work/input" > "$root/reply" 9>&- 2> "$root/client.error" & client=$!
    tries=0
    while :;do
        set -- "$root"/server/connections/slots/*
        slot=$1
        [ ! -f "$slot/actors-ready" ] || [ ! -s "$slot/input-pid" ] || break
        tries=$((tries+1));[ "$tries" -lt 100 ];kill -0 "$server";sleep .1
    done
    cat "$slot/controller" "$slot/actors" "$slot/input-pid" "$root/server/native-pids" > "$work/owned-$signal"
    while IFS= read -r child;do kill -0 "$child";done < "$work/owned-$signal"
    kill -"$signal" "$server"
    status=0;wait "$server" || status=$?
    server=
    if [ "$signal" = TERM ];then expected=143;else expected=137;fi
    [ "$status" -eq "$expected" ]
    stop_children "$client";client=
    tries=0
    while :;do
        alive=no
        while IFS= read -r child;do
            if kill -0 "$child" 2>/dev/null;then alive=yes;fi
        done < "$work/owned-$signal"
        [ "$alive" = yes ] || break
        tries=$((tries+1));[ "$tries" -lt 200 ];sleep .01
    done
done
printf 'PASS: shared uTP listener TERM/KILL removes native socket, controller, guards, application actors and blocked read\n'
