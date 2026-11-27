set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc
. "$ICE_ROOT/browser-tcp.sh"
[ -z "${TCP_POLL_SOURCE-}" ]||. "$TCP_POLL_SOURCE"
root=$(mktemp -d /private/tmp/webtorrent-tcp-stage.XXXXXXXX)
trap 'rm -rf "$root"' 0
mkdir "$root/tcp" "$root/tcp-meta"
tcp_serial=0;restart_serial=1
printf '1 old 1 old passive\n258 new 1 new passive\n' >"$root/bases"
for id in 1 258;do
 directory=$root/base$id/connections/1
 mkdir -p "$directory/stun"
 : >"$directory/ready"
 printf 'peer\n' >"$directory/peer.endpoint"
 printf 'queued-first-check\n' >"$directory/stun/0"
done
browser_tcp_endpoints(){ :; }
ice_event(){
 case $1 in
  tcp-open)
   if [ "$3" != passive ]||[ "$4" = new ]&&[ "$restart_state" != checking ];then event=INVALID
   else event=TCP-OPEN;fi;;
  *) return 1;;
 esac
}
browser_tcp_ready(){ printf '%s\n' "$1" >>"$root/ready"; }
for restart_state in gather-offer gather-answer await-answer resolve;do
 browser_tcp_discover
 [ "$tcp_serial" -eq 1 ]&&[ "$(cat "$root/base1/connections/1/registry")" = 1 ]
 [ ! -f "$root/base258/connections/1/registry" ]&&[ ! -f "$root/base258/connections/1/stop" ]
 [ "$(cat "$root/base258/connections/1/stun/0")" = queued-first-check ]
done
restart_state=checking
browser_tcp_discover;browser_tcp_discover
[ "$tcp_serial" -eq 2 ]&&[ "$(cat "$root/base258/connections/1/registry")" = 2 ]
[ "$(wc -l <"$root/ready")" -eq 2 ]
[ "$(cat "$root/base258/connections/1/stun/0")" = queued-first-check ]
printf 'PASS: staged TCP listeners retain early checks until restart credentials and candidates are active; old listeners stay usable\n'
