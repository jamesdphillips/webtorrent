set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc;export LIB_DIR ICE_ROOT
. "$LIB_DIR/native/datagram.sh"
. "$LIB_DIR/core/clock.sh"
. "$ICE_ROOT/browser-tcp-local.sh"
work=$(mktemp -d /private/tmp/webtorrent-tcp-gather.XXXXXXXX)
root=$work;id=0;jobs=;clients=;checks=0
clean(){
 code=$?;trap '' HUP INT TERM
 for directory in "$root"/base* "$root"/client*;do [ ! -d "$directory" ]||: >"$directory/stop";done
 stop_children $clients $jobs
 if [ "$code" = 0 ]&&[ "${KEEP_WORK-no}" != yes ];then rm -rf "$work"
 else printf 'Gather files: %s\n' "$work" >&2;fi
}
trap clean 0;trap 'exit 143' HUP INT TERM
check(){ checks=$((checks+1));[ "$1" = "$2" ]||{ printf 'FAIL: %s: %s != %s\n' "$3" "$1" "$2" >&2;exit 1; }; }
udp_binary=$work/native;build_datagram "$udp_binary"
peer_shell=$(command -v "${ICE_PEER_SHELL-dash}")
ICE_TCP_MAX_CONNECTIONS=2;ICE_TCP_AUTH_TIMEOUT=10000;export ICE_TCP_MAX_CONNECTIONS ICE_TCP_AUTH_TIMEOUT
host=${TCP_OWNER_HOST-127.0.0.1};case $host in 127.0.0.1|::1) ;;*) exit 1;;esac
printf '%s loop\n' "$host" >"$root/hosts"
browser_tcp_local
host=${TCP_OWNER_HOST-127.0.0.1}
listener=$child;listener_base=$root/base2
check "$(wc -l <"$root/bases"|tr -d ' ')" 2 'active and passive candidates'
check "$(awk 'NR==1{print $5}' "$root/bases")" active 'virtual active candidate'
check "$(awk 'NR==2{print $5}' "$root/bases")" passive 'listening passive candidate'
check "$(awk -F: '{print $3}' "$root/base1/endpoint")" 9 'active discard port'
read -r endpoint <"$listener_base/endpoint";port=$(printf '%s\n' "$endpoint"|awk -F: '{print $3}')
[ "$port" -gt 0 ]&&[ "$port" != 9 ];checks=$((checks+1))
native=$work
native_wait(){
 wait_path=$1;wait_pid=$2;wait_limit=$(($(transport_now "$udp_binary")+15000))
 until [ -f "$wait_path" ];do
  kill -0 "$wait_pid" 2>/dev/null||{ [ -f "$wait_path" ]&&return 0;return 1; }
  [ "$(transport_now "$udp_binary")" -lt "$wait_limit" ]||return 1;sleep .025
 done
}
client_open(){
 number=$1;client_base=$root/client$number;mkdir "$client_base"
 cp "$listener_base/host/address" "$client_base/server.address"
 "$peer_shell" "$ICE_ROOT/tcp-active-owner.sh" "$client_base" "$host" "$port" "$host" "$$" "$udp_binary" \
  >"$client_base/log" 2>&1 &client=$!
 clients="$clients $client"
 native_wait "$client_base/ready" "$client"
 : >"$client_base/ice-valid"
}
client_wait(){
 wait "$1"||return 1
 next_clients=
 for child in $clients;do [ "$child" = "$1" ]||next_clients="$next_clients $child";done
 clients=$next_clients
}
. ./test/tcp-gather-capacity.sh
. ./test/tcp-gather-mixed.sh
printf 'PASS: %s TCP gathering, concurrent acceptance, capacity, EOF, reuse and authentication expiry (%s checks)\n' "$host" "$checks"
