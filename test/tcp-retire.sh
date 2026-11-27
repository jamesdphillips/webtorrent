set -eu
cd "$(dirname "$0")/.."
LIB_DIR=$PWD/lib;ICE_ROOT=$LIB_DIR/rtc
. "$ICE_ROOT/browser-tcp.sh"
[ -z "${TCP_POLL_SOURCE-}" ]||. "$TCP_POLL_SOURCE"
work=$(mktemp -d /private/tmp/webtorrent-tcp-retire.XXXXXXXX)
trap 'rm -rf "$work"' 0
root=$work;tcp_jobs=;consent_connection=;udp_binary=unused
mkdir "$root/tcp" "$root/tcp-meta"
: >"$root/bases";: >"$root/events"
transport_now(){ printf '1000\n'; }
ice_event(){
 [ "$#" = 3 ]&&[ "$1" = tcp-lost ]&&[ "$2" = 1000 ]||return 1
 printf '%s\n' "$3" >>"$root/events"
 event=TCP-CLOSED
}
browser_receive_base(){ :; }
connection(){
 serial=$1;path=$root/base$serial/connections/1
 mkdir -p "$path/in" "$path/stun" "$root/tcp-meta/$serial"
 ln -s "$path" "$root/tcp/$serial"
 printf 'passive 4:7f000001:4000:0 4:7f000001:4001:0\n' >"$root/tcp-meta/$serial/route"
 printf '4:7f000001:4000:0\n' >"$path/local.endpoint"
 : >"$path/ready";printf '0\n' >"$path/owner.status"
 : >"$root/tcp-meta/$serial/open";: >"$root/tcp-meta/$serial/ready"
}
gone(){
 [ ! -e "$root/tcp/$1" ]&&[ ! -L "$root/tcp/$1" ]&&[ ! -d "$root/tcp-meta/$1" ]||{
  printf 'FAIL: TCP registry %s survives retirement\n' "$1" >&2;exit 1
 }
}
connection 1
rm -rf "$root/base1"
browser_tcp_poll;browser_tcp_poll
gone 1
[ "$(cat "$root/events")" = 1 ]
connection 2
printf media >"$path/in/0";printf control >"$path/stun/0"
browser_tcp_poll
[ ! -f "$root/tcp-meta/2/lost" ]&&[ "$(cat "$path/in/0")" = media ]&&[ "$(cat "$path/stun/0")" = control ]
rm "$path/in/0";browser_tcp_poll
[ ! -f "$root/tcp-meta/2/lost" ]&&[ -f "$path/stun/0" ]
rm "$path/stun/0";browser_tcp_poll
[ -f "$root/tcp-meta/2/lost" ]
browser_tcp_poll
[ -L "$root/tcp/2" ]&&[ -d "$root/tcp-meta/2" ]
: >"$path/reaped";browser_tcp_poll
gone 2
[ "$(wc -l <"$root/events")" -eq 2 ]
printf 'PASS: missing TCP owner directories retire dangling registries; queued media/control drain and existing passive owners wait for reap\n'
